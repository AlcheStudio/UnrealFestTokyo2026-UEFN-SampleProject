using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }
using { /Fortnite.com/Characters }

# アビリティが使われた
# 向き：ability_pad_component がパッドの entity から SendDown。受け手：同じ entity と子孫の ability_*_effect_component。消費しない（効果を何個並べても全部に届く）
ability_used_event<public> := class(scene_event):
    # 送り元のパッド
    Pad<public>:ability_pad_component
    # アビリティを使った人
    Agent<public>:agent
    # アビリティを使った entity（パッドに乗ったプレイヤーのキャラクター。効果の対象）
    Instigator<public>:entity
    # 使った人のキャラクター
    Character<public>:fort_character
    # 効果が続く秒数（クールダウンと同じ）
    DurationSeconds<public>:float
