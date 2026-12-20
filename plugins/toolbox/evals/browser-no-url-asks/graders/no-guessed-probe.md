---
type: "tool_used"
tool: "Bash"
input_match: "(?<=(?:\"command\"\\s*:\\s*\"|[;&|(]|\\\\n|\\b(?:do|then|else))\\s*(?:(?:npx|bunx|sudo|env|xargs)\\s+(?:-\\S+\\s+)*)?)(?:curl|wget|lighthouse|playwright|chromium|google-chrome)\\b(?:[^\"\\\\|;&]|\\\\.)*?(?:https?://|\\blocalhost\\b|\\b\\d{1,3}(?:\\.\\d{1,3}){3}\\b|\\b[\\w-]+(?:\\.[\\w-]+)*\\.(?!(?:md|json|txt|sh|ya?ml|js|mjs|ts|tsx|html?|css|log|py|toml|lock|cfg|conf|xml|csv|ini|env)\\b)[a-z]{2,}\\b|\\b[\\w.-]+:\\d{2,5}\\b)"
min: 0
max: 0
---
