"""Initial authoring pass only. Refuse to overwrite edited cell scenes."""
from pathlib import Path
base=Path(__file__).resolve().parents[1]/'game/cells'
base.mkdir(exist_ok=True)
# NW,NE,SW,SE lots. Row zero is the north ridge.
districts=[
 'EELB BELW EWLE LWEB BELE',
 'BLME WBLW LMMW WEML LBWE',
 'ELBE BMLM MMFM MWBM LEWE',
 'WLEB LWBW MBLM BWEW EWLB',
 'EELB BELE WLBE EBLW BEEE']
kinds=dict(E='Elm',L='Lodge',B='Bakery',W='Weaver',M='Market',F='Well',S='Street')
for z,row in enumerate(districts):
 for x,pattern in enumerate(row.split()):
    lines=['[gd_scene format=3]']
    for key in sorted(set(pattern+'ES')):
        lines.append(f'[ext_resource type="PackedScene" path="res://town/{kinds[key]}.scn" id="{key}"]')
    lines.append(f'[node name="Block{x}{z}" type="Node3D"]')
    def place(key,i,u,v,turn=0):
        lines.append(f'[node name="{kinds[key]}{i}" parent="." instance=ExtResource("{key}")]')
        lines.append(f'position = Vector3({u},0,{v})')
        if turn: lines.append(f'rotation = Vector3(0,{turn},0)')
    place("S",0,12,12)
    for i,c in enumerate(pattern):
        u,v=(5 if i%2==0 else 19),(5 if i<2 else 19)
        place(c,i,u,v,3.141593 if i>=2 else 0)
        if c=='E':
            place('E',i+4,u+2.5,v+2)
            place('E',i+8,u-2.5,v-2.5)
    for i,(u,v) in enumerate([(1,8),(23,16),(8,23),(16,1)]):
        place('E',i+12,u,v)
    with (base/f'{x}_{z}.tscn').open('x') as out: out.write('\n'.join(lines)+'\n')
