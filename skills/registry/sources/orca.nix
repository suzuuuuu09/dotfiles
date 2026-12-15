{
  # Orca CLI のバージョンとスキル内容を揃えるため、llm-agents の orca と同じタグ (v1.4.308) に固定する
  pin = {
    type = "github";
    branch = "main";
    owner = "stablyai";
    repo = "orca";
    at = "793dd75aa78902f328be633ec0dff17550b74cb3";
  };

  subdir = "skills";
}
