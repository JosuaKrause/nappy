"""Uses of the engine's services in src/ (uses, files), comments and strings stripped."""
import graph as G,re
I={p:G.nos(i['code']) for p,i in G.info.items()}
T={
'bodies and slides':[r'move_and_slide',r'move_and_collide',r'CharacterBody2D',r'StaticBody2D',r'CollisionShape2D',r'CollisionPolygon2D',r'Area2D',r'collision_layer',r'collision_mask',r'RectangleShape2D',r'CircleShape2D',r'ConvexPolygonShape2D',r'ConcavePolygonShape2D',r'CapsuleShape2D',r'PhysicsServer2D',r'direct_space_state|intersect_(?:ray|shape|point)',r'RayCast2D',r'body_entered|body_exited|area_entered'],
'random':[r'RandomNumberGenerator',r'randi_range',r'randf_range',r'\brandf\(',r'\brandi\(',r'randfn',r'rand_weighted',r'randomize',r'\bhash\(',r'\.hash\(\)',r'rand_from_seed',r'\.shuffle\(',r'pick_random',r'FastNoiseLite',r'\.seed\b',r'\.state\b'],
'maths':[r'Vector2\b',r'Vector2i\b',r'Rect2\b',r'Rect2i\b',r'Transform2D',r'PackedVector2Array',r'Geometry2D\.\w+',r'Curve2D',r'Curve\b',r'AStar\w*',r'\blerp\w*\(|smoothstep\(|move_toward\(',r'\bsin\(|\bcos\(|\batan2\(|\.angle\(|\.rotated\(|from_angle|\bexp\(|\bpow\('],
'time and tree':[r'func _process\b',r'func _physics_process\b',r'create_timer|Timer\b',r'\bawait\b',r'create_tween|Tween\b',r'process_mode|PROCESS_MODE_\w+',r'\.paused\b',r'Engine\.\w+',r'Time\.\w+',r'\bsignal\b',r'\.connect\(',r'\.emit\(',r'add_child\(',r'queue_free\(|\.free\(',r'get_tree\(',r'add_to_group|get_nodes_in_group|get_first_node_in_group|is_in_group',r'WorkerThreadPool|Thread\b|Mutex',r'call_deferred|set_deferred',r'physics_interpolation|PHYSICS_INTERPOLATION\w*|reset_physics_interpolation',r'Callable\b',r'WeakRef|weakref'],
'drawing':[r'func _draw\b',r'draw_\w+\(',r'queue_redraw',r'Sprite2D\b',r'AnimatedSprite2D',r'TileMap\w*|TileSet\w*',r'MultiMesh\w*',r'Polygon2D\b',r'Line2D',r'CPUParticles2D|GPUParticles2D',r'z_index|z_as_relative',r'y_sort_enabled',r'y_sort_origin',r'show_behind_parent',r'clip_children',r'ShaderMaterial',r'Shader\b',r'CanvasItemMaterial',r'blend_mode|BLEND_MODE\w*',r'CanvasGroup|BackBufferCopy',r'CanvasModulate',r'PointLight2D|DirectionalLight2D|LightOccluder2D',r'SubViewport\w*',r'CanvasLayer\b',r'Camera2D\b',r'\.modulate|self_modulate',r'RenderingServer\.\w+',r'VisibleOnScreen\w+',r'texture_filter|TEXTURE_FILTER\w*',r'Gradient\w*',r'AtlasTexture',r'NinePatchRect|StyleBox\w*',r'ImageTexture|Image\b',r'get_image\('],
'text and menus':[r'Label\b',r'RichTextLabel',r'Button\b',r'CheckBox|CheckButton|OptionButton',r'HSlider|VSlider|Slider\b',r'\w*Container\b',r'Font\w*|ThemeDB|Theme\b',r'draw_string\w*|draw_multiline\w*',r'Panel\w*\b',r'ColorRect|TextureRect',r'grab_focus|focus_\w+',r'LineEdit|TextEdit',r'\btr\('],
'input':[r'func _(?:unhandled_|gui_|unhandled_key_)?input\b',r'Input\.\w+',r'InputEvent\w+',r'InputMap'],
'sound':[r'AudioStream\w*',r'AudioServer\.\w+'],
'files and web':[r'FileAccess',r'ConfigFile',r'JSON\b',r'DirAccess',r'user://',r'JavaScriptBridge',r'HTTPRequest|HTTPClient',r'DisplayServer\.\w+',r'OS\.\w+',r'ResourceLoader|\bload\(',r'preload\(',r'store_var|get_var|var_to_\w+|bytes_to_var|str_to_var',r'ProjectSettings|EngineDebugger|Performance\.'],
'language':[r'Dictionary\b',r'Array\[',r'\bVariant\b',r'is_instance_valid',r'instance_from_id|get_instance_id',r'sort_custom',r'\bfunc\s*\(',r'\bstatic var\b',r'\.duplicate\('],
}
import collections
for s,ps in T.items():
    print('##',s)
    for r in ps:
        c=collections.Counter();n=0;f=0
        for p,t in I.items():
            m=re.findall(r'(?<![\w])(?:'+r+')' if r[0].isalnum() else r,t)
            if m:f+=1;n+=len(m);c.update(x if isinstance(x,str) else x[0] for x in m)
        if n:print(f'{r[:52]:54}{n:6}{f:5}  ',' '.join(f'{k}:{v}' for k,v in c.most_common(9)) if len(c)>1 else '')
        else:print(f'{r[:52]:54}     -')
