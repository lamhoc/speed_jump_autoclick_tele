# CookieFactory (PS99_KizHub)

Standalone Luau automation & control panel for **My Cookie Factory** (Roblox PlaceId `118004288206075`).

## Quick Load

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/lamhoc/speed_jump_autoclick_tele/main/PS99_KizHub/CookieFactory/main.lua"))()
```

## Controls
- **Drag title bar**: Move panel
- **Right Control**: Toggle UI visibility
- **X button**: Cleanly destroy GUI, disconnect all listeners, stop all loops, and restore original `Remotes.Customer.OnClientInvoke`

## Features
- **Instant Sell**: Hooks `Remotes.Customer.OnClientInvoke` to complete customer sales immediately without walk/wait delay.
- **Auto Pick & Place**: Waits until a conveyor stack reaches `CookieLimit` before teleporting once to collect and place cookies on the table (with shared teleport lock `promptBusy` and working-state check).
- **Auto Dough**: Restocks dough bowls when `Fullness < DoughLimit`.
- **Auto Work Stages**: Triggers manual conveyor stages 1–4 when cookies are ready.
- **Auto Buy Upgrades**: Buys affordable money-only upgrades (skips Robux & maxed buttons).
- **Auto Touch Pads**: Touches affordable money-only `PurchaseButtons` (explicitly skips `BillboardButton` and any Robux/Gamepass/DevProduct pads).
- **Auto Expand Areas**: Expands affordable unlocked areas via `Remotes.Expand` and `Remotes.ExpandFinished`.
- **Auto Rebirth**: Defaults to `OFF` to prevent unintended resets.
- **Claim Offline Cash**: Automatically claims available offline earnings on startup.
- **Anti-AFK**: Prevents 20-minute idle kicks via `VirtualUser`.
