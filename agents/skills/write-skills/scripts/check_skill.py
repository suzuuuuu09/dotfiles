#!/usr/bin/env python3
"""Report mechanical problems in Agent Skill directories, one per line.

Usage: check_skill.py SKILL_DIR...
Requires Python 3.10 or later.

Token counts are estimates: Anthropic's glossary gives about 3.5 English
characters per token, and newer tokenizers produce about 30% more tokens,
so this assumes 2.7 characters per token.

Exit status: 0 no errors (warnings allowed), 1 errors found, 2 usage error.
"""

import ast
import os
import re
import subprocess
import sys
from pathlib import Path

MAX_NAME = 64
IDEAL_DESCRIPTION = 500
MAX_DESCRIPTION = 1024
IDEAL_BODY_LINES = 150
MAX_BODY_LINES = 499
MAX_BODY_TOKENS = 5000
ENGLISH_CHARACTERS_PER_TOKEN = 2.7
MAX_REFERENCE_LINES = 100
VAGUE_NAMES = {
    "helper",
    "helpers",
    "util",
    "utils",
    "tool",
    "tools",
    "document",
    "documents",
    "data",
    "file",
    "files",
}

SPEC_FIELDS = {
    "name",
    "description",
    "license",
    "compatibility",
    "metadata",
    "allowed-tools",
}


def split_frontmatter(text):
    match = re.match(r"---\n(.*?)\n---(?:\n|$)(.*)", text, re.DOTALL)
    return match.groups() if match else None


def raw_field(frontmatter, key):
    match = re.search(
        rf"^{key}:[ \t]*(.*(?:\n[ \t]+.*|\n(?=\n|[ \t]))*)", frontmatter, re.MULTILINE
    )
    return match[1].strip() if match else ""


def read_field(frontmatter, key):
    value = re.sub(r"^[>|][+-]?\d?[ \t]*\n", "", raw_field(frontmatter, key))
    value = " ".join(value.split())
    if len(value) > 1 and value[0] == value[-1] and value[0] in "'\"":
        value = value[1:-1]
    return value


def check_yaml(frontmatter):
    for key in ("name", "description"):
        value = raw_field(frontmatter, key)
        if re.match(r"[>|][+-]?\d?[ \t]*\n", value):
            continue

        if value[:1] in ("'", '"'):
            closed = r"'(?:[^']|'')*'" if value[0] == "'" else r'"(?:[^"\\]|\\.)*"'
            valid = re.fullmatch(closed + r"(?:\s+#.*)?", value, re.DOTALL)
        else:
            valid = not re.search(r":(?:\s|$)|\s#|^[\[\]{},&*!|>%@`#]|^[-?]\s", value)
        if not valid:
            yield f"{key}: invalid or truncated as YAML, quote it or use a '>-' block"


def check_name(name, directory):
    if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", name) or len(name) > MAX_NAME:
        yield f"name '{name}': use 1-{MAX_NAME} lowercase letters, digits, and single inner hyphens"
    if re.search("claude|anthropic", name):
        yield f"name '{name}': remove the reserved word"
    if name in VAGUE_NAMES:
        yield f"name '{name}': too vague, say what the skill does"
    if name != directory:
        yield f"name '{name}': does not match directory '{directory}'"


def check_description(description):
    if not description:
        yield "description: missing or empty"
    if len(description) > MAX_DESCRIPTION:
        yield f"description: {len(description)} characters, the limit is {MAX_DESCRIPTION}"
    elif len(description) > IDEAL_DESCRIPTION:
        yield f"warning: description: {len(description)} characters, aim for {IDEAL_DESCRIPTION}"
    if re.search(r"</?[A-Za-z][^>]*>", description):
        yield "description: remove the XML tag"
    if re.search(
        r"\b(I(?!/)|[Ww]e|[Yy]ou|[Mm]y|[Oo]ur|[Yy]our)\b", strip_quotes(description)
    ):
        yield "warning: description: write in the third person"


def strip_quotes(text):
    text = re.sub(r"^ *(```|~~~).*?^ *\1", "", text, flags=re.MULTILINE | re.DOTALL)
    return re.sub(
        r"`[^`\n]*`|\"[^\"\n]*\"|(?<!\w)'.*?'(?!\w)|「[^」\n]*」|“[^”\n]*”", "", text
    )


def check_portability(frontmatter, body):
    fields = set(re.findall(r"^([\w-]+):", frontmatter, re.MULTILINE))
    for field in sorted(fields - SPEC_FIELDS):
        yield f"warning: frontmatter: '{field}' is not in the Agent Skills specification"

    if re.search(r"(?:^|\s)!`[^`\n]+`|^ *```!", body, re.MULTILINE):
        yield "warning: SKILL.md: only Claude Code expands !`command`, tell the agent to run it"
    for variable in sorted(set(re.findall(r"\$ARGUMENTS|\$\{CLAUDE_\w+\}", body))):
        yield f"warning: SKILL.md: only Claude Code expands {variable}"


def check_prose(label, text):
    for path in re.findall(r"(?:references?|scripts|assets)\\[\w.\\-]+", text):
        yield f"{label}: '{path}' needs forward slashes"

    if re.search(r"[ぁ-んァ-ヶ一-龠]", strip_quotes(text)):
        yield f"warning: {label}: Japanese outside quotes, translate it unless the wording matters"

    current = re.sub(
        r"^(#+) Old patterns.*?(?=^(?!\1#)#|\Z)", "", text, flags=re.MULTILINE | re.DOTALL | re.IGNORECASE
    )
    for date in re.findall(
        r"\b(?:before|after|until|since|as of) (?:[A-Z][a-z]+ )?20\d\d\b",
        strip_quotes(current),
        re.IGNORECASE,
    ):
        yield f"warning: {label}: '{date}' will go stale, remove it or move it to 'Old patterns'"


def estimate_tokens(text):
    ascii_length = sum(character.isascii() for character in text)
    return round(ascii_length / ENGLISH_CHARACTERS_PER_TOKEN) + len(text) - ascii_length


def check_body_size(body):
    lines = len(body.splitlines())
    tokens = estimate_tokens(body)

    if lines > MAX_BODY_LINES:
        yield f"SKILL.md: body is {lines} lines, the limit is {MAX_BODY_LINES}"
    elif lines > IDEAL_BODY_LINES:
        yield f"warning: SKILL.md: body is {lines} lines, aim for {IDEAL_BODY_LINES}"
    if tokens > MAX_BODY_TOKENS:
        yield f"SKILL.md: body is about {tokens} tokens, the limit is {MAX_BODY_TOKENS}"


def linked_paths(text):
    prose = re.sub(r"^ *(```|~~~).*?^ *\1", "", text, flags=re.MULTILINE | re.DOTALL)
    links = re.findall(r"\]\(([^)\s#]+)", re.sub(r"`[^`\n]*`", "", prose))
    code = re.findall(r"`((?:\./)?(?:references|scripts|assets)/[\w./-]*\w)`", prose)

    return {path for path in links if not re.match(r"[a-z]+:|/|~", path)} | set(code)


def check_files(skill, body):
    linked = linked_paths(body)
    for path in sorted(linked):
        if not (skill / path).exists():
            yield f"SKILL.md: '{path}' does not exist"
    commands = re.findall(r"\b(?:python3?|bash|sh) (?:\./)?(scripts/[\w./-]*\w)", body)
    for path in sorted(set(commands) - linked):
        if not (skill / path).exists():
            yield f"warning: SKILL.md: '{path}' does not exist in this skill"

    reachable = {(skill / path).resolve() for path in linked}
    references = {file.resolve() for file in (skill / "references").rglob("*.md")}
    references |= {
        file
        for file in reachable
        if file.suffix == ".md" and skill.resolve() in file.parents
    }
    for reference in sorted(references):
        label = reference.relative_to(skill.resolve())
        text = reference.read_text(encoding="utf-8")
        yield from check_prose(label, text)

        if re.fullmatch(r"(doc|file)s?[-_]?\d*", reference.stem, re.IGNORECASE):
            yield f"{label}: name the file after its content"
        if reference.resolve() not in reachable:
            yield f"{label}: link it directly from SKILL.md"
        if len(text.splitlines()) > MAX_REFERENCE_LINES and not re.search(
            r"^#+ .*(contents|目次)|^ *(?:[-*]|\d+\.) \[[^\]\n]+\]\(#",
            text,
            re.MULTILINE | re.IGNORECASE,
        ):
            yield f"{label}: over {MAX_REFERENCE_LINES} lines, add a table of contents"

        for path in sorted(linked_paths(text)):
            if not (reference.parent / path).exists() and not (skill / path).exists():
                yield f"{label}: '{path}' does not exist"


def imported_modules(tree):
    modules = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            modules.update(alias.name for alias in node.names)
        elif isinstance(node, ast.ImportFrom):
            names = [alias.name for alias in node.names] if node.level else []
            modules.update([node.module] if node.module else names)
    return modules


def check_scripts(skill, body):
    references = (skill / "references").rglob("*.md")
    docs = "\n".join([body, *(file.read_text(encoding="utf-8") for file in references)])
    sources = {
        file: file.read_text(encoding="utf-8")
        for file in sorted((skill / "scripts").rglob("*"))
        if file.suffix in {".py", ".sh"} and not file.name.startswith("test_")
    }
    local = {
        part
        for file in sources
        for part in file.relative_to(skill).with_suffix("").parts
    }

    imports = {}
    for script, source in sources.items():
        if script.suffix == ".py":
            try:
                imports[script] = imported_modules(ast.parse(source))
            except SyntaxError as error:
                yield f"{script.relative_to(skill)}: syntax error on line {error.lineno}"
    libraries = {
        module.split(".")[-1] for modules in imports.values() for module in modules
    }

    for script, source in sources.items():
        label = script.relative_to(skill)
        if script.stem not in libraries and script.name != "__init__.py":
            if script.name not in docs:
                yield f"{label}: say in SKILL.md whether to run or read it"
            if "usage" not in source.lower():
                yield f"{label}: document its purpose and usage"

        packages = {module.split(".")[0] for module in imports.get(script, ())}
        for package in sorted(packages - sys.stdlib_module_names - local):
            if package not in docs:
                yield f"{label}: list the required package '{package}' in SKILL.md"


def check_registration(skill):
    skill = skill.resolve()
    root = next((p for p in skill.parents if (p / "agents/skills/README.md").is_file()), None)
    if root is None or root / "agents/skills" not in skill.parents:
        return

    path = skill.relative_to(root / "agents/skills").as_posix()
    if f"]({path})" not in (root / "agents/skills/README.md").read_text(encoding="utf-8"):
        yield f"agents/skills/README.md: add '{path}' to the skill list"

    untracked = subprocess.run(
        ["git", "-C", skill, "ls-files", "--others", "--exclude-standard"],
        check=False,
        capture_output=True,
        text=True,
    )
    if untracked.returncode != 0:
        yield f"git: cannot list untracked files: {untracked.stderr.strip()}"
    for file in untracked.stdout.splitlines():
        yield f"{file}: untracked, stage it before building"


def check_skill(skill):
    skill_file = skill / "SKILL.md"
    if not skill_file.is_file():
        yield "SKILL.md: missing"
        return

    parts = split_frontmatter(skill_file.read_text(encoding="utf-8"))
    if parts is None:
        yield "SKILL.md: missing frontmatter"
        return
    frontmatter, body = parts

    yield from check_yaml(frontmatter)
    yield from check_name(read_field(frontmatter, "name"), skill.name)
    yield from check_description(read_field(frontmatter, "description"))

    yield from check_portability(frontmatter, body)
    yield from check_body_size(body.strip())

    yield from check_prose("SKILL.md", frontmatter + "\n" + body)
    yield from check_files(skill, body)
    yield from check_scripts(skill, body)
    yield from check_registration(skill)


def main(arguments):
    if arguments in (["-h"], ["--help"]):
        print(__doc__.strip())
        return 0
    if not arguments or arguments[0].startswith("-"):
        print(__doc__.strip(), file=sys.stderr)
        return 2

    found = False
    for argument in arguments:
        skill = Path(os.path.abspath(argument))
        if skill.name == "SKILL.md":
            skill = skill.parent

        try:
            problems = list(check_skill(skill))
        except (OSError, UnicodeDecodeError) as error:
            problems = [f"cannot read: {error}"]
        for problem in problems:
            if problem.startswith("warning: "):
                print(f"{skill.name}: {problem}")
            else:
                found = True
                print(f"{skill.name}: error: {problem}")
    return int(found)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
