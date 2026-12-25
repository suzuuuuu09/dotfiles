# fzfのデフォルトオプション設定
set -gx FZF_DEFAULT_COMMAND "fd --hidden --strip-cwd-prefix --exclude .git"
# 候補を移動するたびに fish の設定を読み込まないよう、プレビューは sh で動かす
set -gx FZF_DEFAULT_OPTS "
  --height=40%
  --with-shell='sh -c'
  --preview '
    p={}
    case \"\$p\" in \"~/\"*) p=\"\$HOME/\${p#??}\" ;; esac
    if [ -d \"\$p\" ]; then
      eza -a --tree --level=1 --icons --group-directories-first --color=always --ignore-glob=.DS_Store,.git \"\$p\"
    else
      bat --style=numbers --color=always --line-range :500 \"\$p\"
    fi
  '
	--color=fg:#e5e9f0,bg:-1,hl:#81a1c1
  --color=fg+:#e5e9f0,bg+:-1,hl+:#81a1c1
  --color=info:#ebcb8b,prompt:#81a1c1,pointer:#81a1c1
  --color=marker:#a3be8c,spinner:#b48ead,header:#a3be8c
  --layout=reverse --border
"

bind \co fzf-directory
bind \cg fzf-ghq
