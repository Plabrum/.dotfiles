# spotify_player cheat sheet

Default keybindings. Press `?` in the app for the authoritative list for the
installed version. Override bindings in `keymap.toml` next to `app.toml`.

## Playback
| Key | Action |
|---|---|
| `space` | Play/pause |
| `n` / `p` | Next / previous track |
| `+` / `-` | Volume up / down |
| `_` | Mute |
| `>` / `<` | Seek forward / back |
| `C-s` | Toggle shuffle |
| `C-r` | Cycle repeat |
| `D` | Pick output device |

## Moving around
| Key | Action |
|---|---|
| `j` / `k` or arrows | Down / up |
| `g g` / `G` | Top / bottom of list |
| `enter` | Play or open the selected item |
| `esc` | Back or close popup |
| `/` | Filter the current list |
| `?` | Help (all keybindings) |
| `q` | Quit |

## Pages
| Key | Page |
|---|---|
| `g s` | Search |
| `g L` | Library |
| `g y` | Liked tracks |
| `g r` | Recently played |
| `g t` | Top tracks |
| `g l` | Lyrics |
| `g space` | Currently playing context |
| `z` | Queue |
| `u p` / `u a` / `u A` | Your playlists / followed artists / saved albums |

## Actions
| Key | Action |
|---|---|
| `a` | Actions for the current track (like, add to playlist, go to artist/album) |
| `g a` / `C-space` | Actions for the selected item |

## CLI (controls the running instance)
```sh
spotify_player playback play-pause
spotify_player playback next
spotify_player playback volume 50
spotify_player like                     # like the current track
spotify_player search "radiohead"
spotify_player get key playback         # current playback info as JSON
spotify_player connect --name "MacBook" # switch device
```

## Setup notes
- `client_id` in `app.toml` is a personal app from
  https://developer.spotify.com/dashboard. Auth is PKCE, so no client secret is
  needed. The app must have redirect URI `http://127.0.0.1:8989/login` (not
  `localhost`), Web API enabled, and your account under User Management.
- Built-in streaming (librespot) needs Spotify Premium. Otherwise press `D` and
  pick another device.
- Logs and auth cache live in `~/.cache/spotify-player/`.
