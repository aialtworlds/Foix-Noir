"""Personagens da Cena 1 gerados com o MPFB (MakeHuman para Blender).
Uso: python art/blender/personagens.py <caminho_do_mpfb2/src>
Primeiro passo: testar se o MPFB carrega e cria um humano com esqueleto compatível com o Mixamo."""
import sys
import bpy

MPFB_SRC = sys.argv[-1]
sys.path.insert(0, MPFB_SRC)
bpy.ops.wm.read_factory_settings(use_empty=True)

import mpfb  # noqa: E402

mpfb.register()
print("MPFB registrado")

from mpfb.services.humanservice import HumanService  # noqa: E402
from mpfb.services.targetservice import TargetService  # noqa: E402

macro = TargetService.get_default_macro_info_dict()
print("macros padrão:", macro)
macro["gender"] = 0.0
macro["age"] = 0.5
macro["muscle"] = 0.45
macro["weight"] = 0.42
macro["height"] = 0.55
clara = HumanService.create_human(macro_detail_dict=macro)
print("humano:", clara.name, len(clara.data.vertices), "vértices, dimensões", tuple(round(d, 2) for d in clara.dimensions))
rig = HumanService.add_builtin_rig(clara, "mixamo")
print("esqueleto:", rig.name if rig else None, len(rig.data.bones) if rig else 0, [b.name for b in rig.data.bones][:6] if rig else [])
