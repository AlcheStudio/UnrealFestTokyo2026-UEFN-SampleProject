using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Itemization }
using { /Fortnite.com/Itemization }

# プレイヤー（agent も entity）の子孫から、武器を入れるホットバーのインベントリを探す
(Agent:agent).FindWeaponHotbar<internal>()<decides><transacts>:inventory_component =
    first:
        Hotbar : Agent.FindDescendantComponents(fort_inventory_weapon_hotbar_component)
        Hotbar
