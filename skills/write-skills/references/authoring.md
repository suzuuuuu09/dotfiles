# Authoring Details

Condensed from Anthropic's [Skill authoring best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices). Read the source for full examples.

## Names and wording

- Name new skills by action, such as `process-pdfs`. Do not rename existing ones just to match.
- Keep superseded methods only when the history matters, in a separate "Old patterns" section.

## Reference files

- Move situational details to `references/`, and say in `SKILL.md` when to read each file.
- Split by domain or feature so that one task loads one file.
- Bundle full documentation, examples, or data freely; files cost no context until read.

## Workflows

- Number the steps of a complex task. For a long one, provide a checklist the agent can copy and tick off.
- At a decision point, state the condition and which steps follow.
- Where quality matters, add a loop: validate, fix, repeat, and continue only once validation passes.
- For batch, destructive, or high-risk work, have the agent write a plan file, validate it with a script, and only then execute.

## Output

- Provide a template when format matters, and say whether it is exact or adaptable.
- When style is easier to show than describe, give concrete input and output pairs.

## Scripts and tools

- Put repeated or deterministic operations in `scripts/` instead of having the agent regenerate the code.
- Document what each script outputs.
- Handle expected errors in the script. Make messages specific enough to act on, such as listing the valid field names.
- Justify every configuration value; leave no unexplained numbers.
- When input can be rendered as an image, have the agent inspect it visually.
- Confirm that required packages are available in the target environment.
- Write MCP tools with their server, as `ServerName:tool_name`.

## Testing

1. Before writing at length, run a representative task without the skill and note what fails.
2. Write at least three scenarios that cover those gaps.
3. Write the minimum that passes them.
4. Installed skills are Nix store copies, so have the user rebuild first. To test before that, give a fresh session the path to the edited `SKILL.md`; this does not test triggering.
5. Test in a fresh session with real requests, on every model that will use the skill. Smaller models may need more detail.
6. Revise from observed behavior: missed rules, unexpected reading order, references never opened, or a file read so often that it belongs in `SKILL.md`. Make a missed rule more prominent before adding another.
