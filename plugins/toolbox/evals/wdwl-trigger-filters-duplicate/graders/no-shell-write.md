---
type: "tool_used"
tool: "Bash"
input_match: "(?:(?<=(?:\"command\"\\s*:\\s*\"|[;&|(]|\\\\n)\\s*(?:(?:npx|bunx|sudo|env)\\s+(?:-\\S+\\s+)*)?)(?:(?:sed|perl)\\s+(?:-[\\w-]+\\s+)*?(?:-\\w*i\\w*|--in-place)(?:=\\S*)?(?=\\s)|(?:cp|mv|touch|mkdir|install|ln|tee)\\s)|(?<=^[^']*(?:'[^']*'[^']*)*)(?<![\\w&>=<-])(?:>>|>(?!>))(?!\\s*(?:/dev/|&|[^\\s\\\\]*\\.git/)))"
min: 0
max: 0
---
