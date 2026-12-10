# Enemy model (M6.4b)

The astral jelly (lab spike `enemy-02-astral-jelly`, ElementWeaver-Visual-Experiment): original code and shaders, no third-party assets.
`jelly_layer.gd` draws every live enemy into the character layer's SubViewport (shared camera and light). The 2D pawns of these archetypes are made transparent (instance colour alpha 0). Hit recoil (the shader's hit code and age) and hit-stop juice are M6.4c; they stay at 0 here.
`--no-enemy-model` restores the 2D discs.
