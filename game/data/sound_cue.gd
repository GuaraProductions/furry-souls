class_name SoundCue
extends Resource
## One sound and its volume. For a repeated sound, use an AudioStreamRandomizer
## (game/data/audio/) as the stream, so it varies in take, pitch and volume.

@export var stream: AudioStream
@export_range(-40.0, 12.0, 0.5) var volume_db: float = 0.0
