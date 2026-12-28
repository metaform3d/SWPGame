# Jynx features this game could use

Found while porting the game from Phaser (`../swp_game_site`). Nothing here blocks the game; each
entry says what it does for now.

| Feature | Why | For now |
|---|---|---|
| App icons (window, taskbar, web favicon) | `Assets/favicon.ico` came over from the site. | The file is there, unused. `Assets` is copied to the web build, so `assets/favicon.ico` already exists there. |
| A sprite colour that multiplies | Phaser's tint multiplies each channel. `SpriteInfo` can only scale all three alike (`fade`) and add a colour (`tint`), though `Canvas.drawImage` multiplies. | The laser's burn is half the sprite, half the burn colour: a flatter flash. |
| A fixed-size layer scaled to fit | A game with a fixed field wants "1280 x 720 units, as big as fits, centred". `LayerPlacement.size` is worked out from the parent, but `scale` is a plain number. | `Stage.fit()` sets the placement every frame. |
| Lines and paths among sprites | A `SpriteLayer` holds only images, scaled alike in x and y, so the laser and flight paths can't be stacked between its sprites. A shape instance, or separate x and y scales, would do. | They are drawn by the app, under all the sprites. |
| Which keys are held | Games poll keys each frame (`context.isDown(.space)`). | The app keeps a `Set<Key>` and clears it on `focusLost`. |
| A cap on `FrameTime.delta` | After a pause, such as a hidden browser tab, one frame's delta is the whole pause. | The app caps it at 0.2 s. |
| A sprite pivot as a fraction | `originX`/`originY` are texture pixels, so centring needs the texture's size. | A small `Sprite` initializer in `Stage.swift`. |
