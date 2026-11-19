class_name PhysicsLayers
extends RefCounted
## 3D physics layer bits. The names are also in project.godot [layer_names].
##
## | Layer | Name           | Who is on it                  | Who scans it                 |
## |-------|----------------|-------------------------------|------------------------------|
## | 1     | world          | Floor, walls (CSG)            | Bodies, lock-on line of sight|
## | 2     | player_body    | Player CharacterBody3D        | Enemy bodies                 |
## | 3     | enemy_body     | Enemy CharacterBody3D         | Player and enemy bodies      |
## | 4     | player_hurtbox | Player Hurtbox                | Enemy Hitbox                 |
## | 5     | enemy_hurtbox  | Enemy Hurtbox                 | Player Hitbox                |
##
## Hitbox nodes are on no layer (layer 0). They only scan.

const WORLD: int = 1 << 0
const PLAYER_BODY: int = 1 << 1
const ENEMY_BODY: int = 1 << 2
const PLAYER_HURTBOX: int = 1 << 3
const ENEMY_HURTBOX: int = 1 << 4
