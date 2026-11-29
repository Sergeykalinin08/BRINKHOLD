// Схема определяет правила зон, но не перекрашивает исходные изображения.
var campaign=instance_find(obj_campaign_controller,0);
var faction=0;
if(instance_exists(campaign) && variable_instance_exists(campaign,"corners")) faction=campaign.corners[campaign_corner(grid_x,grid_y)].faction;
var variant=terrain_variant;
var sprites=zone==0?campaign_home_tiles():campaign_tiles((zone==1 || zone==2)?2:faction);
var spr=sprites[variant mod array_length(sprites)];

// Целочисленный масштаб: плитка ровно 74 px, без ресэмплинга.
// Щели между плитками закрывает травяной фон (Draw_0 у obj_grid_controller).
campaign_draw_asset(spr,x,y+global.tile_height/2,global.tile_width/sprite_get_width(spr),c_white,1);
