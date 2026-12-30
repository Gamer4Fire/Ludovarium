using System;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEngine;
public static class MotionCheck {
    public static void Run() {
        var path = "Assets/Motion/";
        var model = AssetDatabase.LoadAssetAtPath<GameObject>(path+"HumanM_Model.fbx");
        var skin = model.GetComponentInChildren<SkinnedMeshRenderer>();
        var mesh = skin.sharedMesh;
        var normals = mesh.normals;
        var clip = AssetDatabase.LoadAllAssetsAtPath(path+"HumanM@Walk01_Forward.fbx").OfType<AnimationClip>().First(a=>!a.name.StartsWith("__"));
        var bounds = new Bounds(skin.transform.TransformPoint(mesh.vertices[0]),Vector3.zero);
        foreach(var vertex in mesh.vertices) bounds.Encapsulate(skin.transform.TransformPoint(vertex));
        var palette = AssetDatabase.LoadAssetAtPath<Texture2D>(path+"HumanAnimations_ColorPalette.png");
        if(mesh.triangles.Length!=31932 || normals.Length!=mesh.vertexCount ||
           normals.Any(n=>Math.Abs(n.magnitude-1)>.01f) || Math.Abs(bounds.size.y-1.818f)>.01f || clip.length<=0)
            throw new Exception("Motion source geometry mismatch "+bounds);
        var mat=AssetDatabase.LoadAssetAtPath<Material>(path+"HumanAnimations_Dummy-Orange.mat");
        var offset=mat.GetTextureOffset("_MainTex").y;
        // The source uses Unlit/Texture. The serialized legacy PBR fields
        // are only inputs to our lit Godot approximation.
        var floats=new SerializedObject(mat).FindProperty("m_SavedProperties.m_Floats");
        float SourceNumber(string key) {
            for(int i=0;i<floats.arraySize;i++) {
                var pair=floats.GetArrayElementAtIndex(i);
                if(pair.FindPropertyRelative("first").stringValue==key)
                    return pair.FindPropertyRelative("second").floatValue;
            }
            throw new Exception("Missing material field "+key);
        }
        var rough=1f-SourceNumber("_Glossiness");
        var metal=SourceNumber("_Metallic");
        if(mat.shader.name!="Unlit/Texture" || mat.mainTexture!=palette)
            throw new Exception("Unexpected source shader or missing palette");
        var moving=AnimationUtility.GetCurveBindings(clip).Count(binding => {
            var curve=AnimationUtility.GetEditorCurve(clip,binding);
            return curve!=null && Math.Abs(curve.Evaluate(0)-curve.Evaluate(.2f))>.0001f;
        });
        if (moving<1 || Math.Abs(offset-.8125f)>.001f || Math.Abs(rough-.864f)>.001f || metal!=0 ||
            Math.Abs(clip.length-.8f)>.001f || palette.width!=128 || palette.height!=128)
            throw new Exception($"Mismatch moving={moving} offset={offset} rough={rough} metal={metal} length={clip.length} shader={mat.shader.name} palette={palette.width}");
        File.WriteAllText(Path.GetFullPath("../../results/m03/unity-motion.txt"),
            FormattableString.Invariant($"triangles={mesh.triangles.Length/3} normals={normals.Length} height={bounds.size.y} width={bounds.size.x} depth={bounds.size.z} bones={skin.bones.Length} walk_seconds={clip.length} shader={mat.shader.name} palette={palette.width}x{palette.height} offset={offset} roughness={rough} metallic={metal} animated_curves={moving}"));
    }
}
