if(global.settings_open || global.mini_menu_open)exit;
var dt=min(delta_time/1000000,0.1);
autosave+=dt;if(autosave>=30){autosave=0;session.save_game();}