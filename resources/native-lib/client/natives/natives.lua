-- The game's UI natives, one function per native: UI apps, UI events, flow blocks
-- and state machines, the feeds, the pause menu's log, databinding and the MP
-- gamer tags. This layer is the only code in the suite that calls them; every
-- other module and resource goes through NativeLib.Natives.<Namespace>. Each
-- function takes Lua values (names or hashes, plain numbers and booleans,
-- DataView structs) and gives Lua values back (booleans, not 1 or 0). Its
-- docblock names the native it calls and what the game's scripts show about it.
-- The research behind them is in docs/notes/ui-natives/

---@class NativeLibNatives
---@field UiApps table UIAPPS: launching, closing and asking about UI apps.
---@field UiEvents table UIEVENTS: the event queues UI apps post to.
---@field UiStateMachine table UISTATEMACHINE: flow blocks and state machines.
---@field UiFeed table UIFEED: tickers, toasts, shards and help texts.
---@field UiStickyFeed table UISTICKYFEED: alerts that stay on screen.
---@field UiLog table UILOG: the pause menu's log of missions and objectives.
---@field UiPrompt table UIPROMPT: the prompts drawn in the world and over menus.
---@field GamerTag table HUD: the MP gamer tags drawn over peds.
---@field Databinding table DATABINDING: the data tree the UI reads.
local Natives = {}
NativeLib.Natives = Natives
