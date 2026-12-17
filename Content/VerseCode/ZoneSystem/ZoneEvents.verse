using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }
using { /Fortnite.com/Characters }

# プレイヤーがボリュームに入った
# 向き：volume_detector_component がボリュームの entity から SendUp。受け手：同じ entity と祖先の component。消費しない
#       受け手は Volume で「どのボリュームの知らせか」を見分ける（自分の entity のボリュームだけに反応するなら Volume = Entity）
volume_entered_event<public> := class(scene_event):
    # 入ったプレイヤー
    Player<public>:player
    # 入ったプレイヤーのキャラクター
    Character<public>:fort_character
    # 送り元のボリュームの entity
    Volume<public>:entity

# プレイヤーがボリュームから出た（キャラクターは入ったときのもの）
# 向き：volume_entered_event と同じ。消費しない
volume_exited_event<public> := class(scene_event):
    Player<public>:player
    Character<public>:fort_character
    Volume<public>:entity
