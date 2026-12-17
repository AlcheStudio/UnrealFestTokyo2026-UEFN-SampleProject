using { /Verse.org/SceneGraph }
using { /Verse.org/Colors }

using { VerseAsset.Mesh }
using { VerseAsset.Material }

# 実行時に組み立てる entity 用に、色付きのキューブのメッシュを作る（当たり判定なし）
MakeCubeMesh<public>(Body:entity, CubeColor:color):SM_TutorialCube =
    Mesh := SM_TutorialCube{Entity := Body}
    set Mesh.Collidable = false
    Paint := M_TutorialCube{}
    set Paint.Color = CubeColor
    set Mesh.BodyMat = Paint

    Mesh

# entity のキューブ（通常の SM_TutorialCube か、ボリューム用の SM_TutorialVolumeCube）を指定した色で塗る
(Target:entity).PaintCube<public>(PaintColor:color):void =
    Body := M_TutorialCube{}
    set Body.Color = PaintColor

    if (Mesh := Target.GetComponent[SM_TutorialCube]):
        set Mesh.BodyMat = Body
    else if (Volume := Target.GetComponent[SM_TutorialVolumeCube]):
        set Volume.BodyMat = Body
