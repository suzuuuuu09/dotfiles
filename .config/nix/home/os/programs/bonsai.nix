{ pkgs, ... }:
let
  # nixpkgs 全体の cudaSupport は大量の再ビルドを招くため、単体で有効化する
  # Q2_0 は b11556 未満だと警告なしに壊れた出力になる
  llama-cpp-cuda = pkgs.llama-cpp.override { cudaSupport = true; };

  bonsai-server = pkgs.writeShellApplication {
    name = "bonsai-server";
    runtimeInputs = [ llama-cpp-cuda ];
    text = ''
      model="$HOME/models/Ternary-Bonsai-2.5-27B-Q2_0.gguf"

      if [[ ! -f "$model" ]]; then
        cat >&2 <<EOF
      モデルファイルがありません: $model
      次のコマンドでダウンロードしてください（7.67 GB）:
        uvx hf download prism-ml/Ternary-Bonsai-2.5-27B-GGUF Ternary-Bonsai-2.5-27B-Q2_0.gguf --local-dir "$HOME/models"
      EOF
        exit 1
      fi

      # サンプリング値はモデルカードの thinking モード推奨値
      exec llama-server \
        --model "$model" \
        -ngl 99 \
        -np 1 \
        -c 65536 \
        -fa on -ctk q8_0 -ctv q8_0 \
        --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0 \
        --host 127.0.0.1 --port 8080
    '';
  };

  bonsai-review = pkgs.writeShellApplication {
    name = "bonsai-review";
    runtimeInputs = with pkgs; [
      curl
      jq
    ];
    text = ''
      if [[ -t 0 ]]; then
        echo "使い方: git diff HEAD~1 | bonsai-review" >&2
        exit 2
      fi

      request=$(jq -Rs '
        if test("\\S") then
          {
            messages: [
              {
                role: "system",
                content: "Review the provided git diff for real bugs, edge cases, logic errors, and security vulnerabilities only. Ignore formatting and style. Be concise and cite file/line context."
              },
              { role: "user", content: . }
            ]
          }
        else
          "レビューする diff が空です\n" | halt_error(2)
        end
      ')

      curl_status=0
      response=$(
        curl -sS --noproxy 127.0.0.1 \
          -H "Content-Type: application/json" \
          --data-binary @- \
          http://127.0.0.1:8080/v1/chat/completions <<<"$request"
      ) || curl_status=$?

      if ((curl_status == 7)); then
        echo "bonsai-server を別タブで起動してください（Ollama にモデルが残っていれば VRAM 確保のため ollama stop してください）" >&2
        exit 1
      elif ((curl_status != 0)); then
        exit "$curl_status"
      fi

      # モデルの読み込み中やコンテキスト超過は、接続できても error が返る
      jq -r '
        if .error then
          "bonsai-server のエラー: \(.error.message? // .error)\n" | halt_error(1)
        else
          .choices[0]
          | .message.content // "",
            if .finish_reason == "length" then
              "コンテキスト上限で回答が途切れました。diff を分割してください\n" | halt_error(1)
            else
              empty
            end
        end
      ' <<<"$response"
    '';
  };
in
{
  home.packages = [
    llama-cpp-cuda
    bonsai-server
    bonsai-review
  ];
}
