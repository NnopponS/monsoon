# OhMyGame studio workflow

[WhiteTowerAI/ohmygame](https://github.com/WhiteTowerAI/ohmygame) inspired this project's development workflow, not its runtime. The game's source of truth remains native Godot 4 / GDScript and this working directory. No API key, credit purchase, external account or OhMyGame server is required by the game. No OhMyGame code or assets are bundled. Upstream's currently documented desktop downloads are Windows x64 and Apple Silicon; the build host is Linux. Its MCP app/server was not available in this build host, so the verification report names the actual local Godot and Playwright tools used.

## Use with OhMyGame on supported desktop

Use its Godot plugin for project editing and keep the existing `project.godot` directory and art in version control. Keep design, references and source assets in the same studio project; keep executable code and preview verification separately reviewable. Follow the upstream [studio integration](https://raw.githubusercontent.com/WhiteTowerAI/ohmygame/main/integrations/skills/ohmygame-studio/SKILL.md) for the external desktop app and connection only if you choose to connect it. Use existing assets by default; provider-backed media generation is optional. No auto-publishing to a substitute host.

## Browser playtest adapter

Serve the exported Godot Web build over HTTP, open its real page with `?playtest=1`, and use `window.__OHMYGAME_PLAYTEST__.snapshot()` in the game window. The read-only snapshot offers screen, X/Y/Z, heading, health, charge, RPG level and points, number of restored sites and final wave. There is no write action on the interface, no remote network connection and no test interface at a normal share URL.

Playtest by issuing actual player inputs. First pass: start, walk, check WASD and compass/map, close overlay, spend an eligible skill point, inspect a clue and resume. Second: clear a site, receive a reward, load a save and verify evidence persists. Third: fail, buy a Legacy upgrade, restart and compare the new seed. Capture the viewport rather than using generated concept art as proof.
