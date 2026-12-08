-- Custom actions first: keymaps.lua binds some of them by name.
require("raimonade.close_pane_or_tab")
require("raimonade.import_theme")
-- Twitch chat: palette action "Twitch Chat: Toggle" (no keybinding).
require("raimonade.twitch_chat")
-- Palette action "Transfer pi Session to Host…" (also /transfer in pi).
require("raimonade.transfer_pi_session")

require("raimonade.resize_mode")
require("raimonade.keymaps")
require("raimonade.smart_splits")
