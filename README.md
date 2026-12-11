<p align="center">
  <img src="assets/ch1_menu/monsoon-logo.png" alt="MONSOON · มรสุม: เสียงจากอีกฝั่ง" width="740">
</p>

# MONSOON · มรสุม: เสียงจากอีกฝั่ง
## Chapter 1 · เที่ยวสุดท้ายที่ไม่ได้กลับ

[Play MONSOON on GitHub Pages](https://nnoppons.github.io/monsoon/)

A Godot 4.7.2 Chapter 1 playtest set in Ban Khlong Tan, October 2004. Investigate the letter and tapes, explore Aunt Mali’s grocery and the market, then follow the mystery to the Lower Pier. This is the Chapter 1 playtest, not the five-ending campaign.

### Play
- **Solo / เล่นคนเดียว:** start Chapter 1 without joining a room.
- **Online / เล่นออนไลน์:** enter a nickname and create a room. Share its six-character code or invite link. Friends can join without an account. Up to four seats are supported. The host starts the chapter, owns shared story choices and must keep the game tab open.
- **Settings / ตั้งค่า:** Thai and English, camera sensitivity, puzzle sound, reduced title motion and controls.

The browser host owns room and story state. Public PeerJS handles rendezvous; WebRTC data channels carry gameplay between browsers. GitHub Pages serves static files. No Cloudflare Worker, hosted MONSOON relay, or account is required for play. Invite codes are not strong authentication: share only with friends you trust. Some firewalls and network combinations block peer-to-peer play. Host loss closes the room; there is no mid-game reconnect or host migration.

### Develop
- Open `project.godot` in Godot 4.7.2 and press **F5** for Solo. Browser online uses the static assets packaged with the Web export. The native-only developer test may use the optional loopback harness in `online/relay`; it is not used by the deployed game.
- **WASD / arrow keys** move, **mouse or Q/R** turns, **E** interacts, **Esc** pauses in Solo or offers to leave a co-op room, and **Tab/Enter** select from menus. **LMB/F** calls the dock bell; **RMB/G** braces. Puzzle cues have a visual equivalent.
- [Web release and local test guide](docs/CH1-WEB-RELEASE.md) · [Credits and licenses](docs/CREDITS.md) · [Chapter 1 canon source](tools/MONSOON_REDESIGN_FINAL/README_START_HERE.md)
- [Previous public main, preserved separately](https://github.com/NnopponS/monsoon/tree/archive/main-before-chapter1-online-20261211).

Created by Worapon Sangsasri (NnopponS) and Dot.
