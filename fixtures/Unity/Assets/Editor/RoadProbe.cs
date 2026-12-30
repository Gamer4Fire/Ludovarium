using UnityEngine;
using System.IO;
public static class RoadProbe {
    // Original mesh only. No support for general scene export.
    public static void Export() {
        var mesh = new Mesh();
        mesh.vertices = new[]{Vector3.zero, Vector3.right, Vector3.up, Vector3.forward};
        mesh.triangles = new[]{0,1,2,0,3,1,0,2,3,1,3,2};
        using(var file = new StreamWriter(Path.Combine(Application.dataPath,"../../probe.obj"))) {
            foreach(var v in mesh.vertices)
                file.WriteLine(System.FormattableString.Invariant($"v {v.x} {v.y} {-v.z}"));
            var t=mesh.triangles;
            for(int i=0;i<t.Length;i+=3)
                file.WriteLine($"f {t[i]+1} {t[i+1]+1} {t[i+2]+1}");
        }
    }
}
