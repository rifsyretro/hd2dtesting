# Optional Unreal Engine 5 editor script.
# Imports the repository sprite sheets and Sol Badguy portrait into /Game/Sprites
# as Paper2D-friendly Texture2D assets with nearest-neighbor filtering.
#
# Usage (Output Log / Python console, or):
#   UnrealEditor-Cmd HD2DTactical.uproject -ExecutePythonScript="Tools/import_sprites_ue5.py"

import os
import unreal

CLASS_IDS = [
    "warrior", "valkyrie", "magician", "witch", "martial_artist", "fight_mistress",
    "clergy", "cleric", "thief", "maid", "archer", "gunner", "ninja", "lady_samurai",
    "armor_knight", "magic_knight", "celestial_host", "celestial_hostess", "professor",
    "wrestler", "pirate", "sage", "dark_knight", "kunoichi", "sorcerer", "asagi",
    "prinny", "imp", "orc", "rabbit", "fairy", "sludge", "slumber_cat", "winged_warrior",
    "undead", "shroom", "flora_beast", "felynn", "sea_angel", "succubus", "chimera",
    "nether_noble", "bear", "dragon_king", "nine_tails", "twin_dragon", "horseman",
    "sol_badguy",
]


def _project_dir():
    return unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir())


def _repo_root():
    return os.path.abspath(os.path.join(_project_dir(), os.pardir))


def _ensure_dir(game_path):
    if not unreal.EditorAssetLibrary.does_directory_exist(game_path):
        unreal.EditorAssetLibrary.make_directory(game_path)


def _import_texture(src_path, dest_path, dest_name):
    if not os.path.isfile(src_path):
        unreal.log_warning("Missing sprite: {}".format(src_path))
        return None
    task = unreal.AssetImportTask()
    task.filename = src_path
    task.destination_path = dest_path
    task.destination_name = dest_name
    task.replace_existing = True
    task.automated = True
    task.save = True
    unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
    asset_path = "{}/{}.{}".format(dest_path, dest_name, dest_name)
    texture = unreal.EditorAssetLibrary.load_asset(asset_path)
    if texture:
        texture.set_editor_property("filter", unreal.TextureFilter.TF_NEAREST)
        texture.set_editor_property("mip_gen_settings", unreal.TextureMipGenSettings.TMGS_NO_MIPMAPS)
        texture.set_editor_property("lod_group", unreal.TextureGroup.TEXTUREGROUP_PIXELS2D)
        texture.set_editor_property("compression_settings", unreal.TextureCompressionSettings.TC_EDITOR_ICON)
        unreal.EditorAssetLibrary.save_asset(asset_path)
    return texture


def main():
    repo = _repo_root()
    _ensure_dir("/Game/Sprites")
    _ensure_dir("/Game/Sprites/Classes")
    _ensure_dir("/Game/Portraits")
    imported = 0
    for class_id in CLASS_IDS:
        dest = "/Game/Sprites/Classes/{}".format(class_id)
        _ensure_dir(dest)
        folder = os.path.join(repo, "assets", "sprites", "classes", class_id)
        for sheet in ("front_dl", "back_ul"):
            src = os.path.join(folder, sheet + ".png")
            if _import_texture(src, dest, sheet):
                imported += 1
    portrait = os.path.join(repo, "assets", "portraits", "unique", "sol_badguy.png")
    if _import_texture(portrait, "/Game/Portraits", "sol_badguy"):
        imported += 1
    unreal.log("Imported {} HD-2D textures into the Content Browser.".format(imported))


if __name__ == "__main__":
    main()
