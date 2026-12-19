var _home_system = location_resolve_system_id(player_home_star);
new_game_seed_init(global.chapter_name, eFACTION.PLAYER, {home_system: _home_system});
if (global.settings.autosave) {
    scr_autosave();
}
