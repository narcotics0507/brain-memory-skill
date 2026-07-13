from pathlib import Path


content = Path("SKILL.md").read_text(encoding="utf-8")
assert content.startswith("---\n"), "SKILL.md must start with YAML frontmatter"
frontmatter = content.split("---", 2)[1]
assert "name: brain-memory" in frontmatter, "frontmatter must name brain-memory"
assert "description:" in frontmatter, "frontmatter must include a description"
print("skill manifest validation passed")
