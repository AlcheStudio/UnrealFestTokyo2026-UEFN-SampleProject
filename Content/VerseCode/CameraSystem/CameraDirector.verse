using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }

# プレイヤーの camera_director_component を探す。無ければ失敗する
# director はキャラクターの entity ではなく、プレイヤー本体（プレイヤーも entity）の子孫にある
(Player:player).FindCameraDirector<internal>()<decides><transacts>:camera_director_component =
    first:
        Director : Player.FindDescendantComponents(camera_director_component)
        Director
