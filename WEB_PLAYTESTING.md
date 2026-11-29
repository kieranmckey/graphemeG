# Web playtesting

The Web export is deployed to GitHub Pages when a commit is pushed to `main`
or `master`. It can also be started manually from the Actions tab with
**Deploy web playtest**.

The Web export includes `data/words7.txt` explicitly: Godot does not include
plain text files automatically. Keep this include filter when changing the
export preset; word validation depends on it.

For the first deployment, set the repository's Pages source to **GitHub Actions**
in **Settings > Pages**. The workflow exports with Godot 4.7.1 and deploys
`build/web`; its URL is shown in the deployment job.

To export locally, install the Godot 4.7.1 export templates and run:

```powershell
godot --headless --editor --path . --import
New-Item -ItemType Directory -Force build\web | Out-Null
godot --headless --path . --export-release "Web" build\web\index.html
```

On the main menu, difficulty changes how the board is split, not which words
are selected. Easy uses the level's larger allowed pieces, Medium splits pieces
into smaller allowed pieces to get as close as possible to halfway between
Easy's piece count and the board's tile count, and Hard uses one piece per tile.
The game shows the resulting piece and tile counts.

The timer shows elapsed time from the start of each level until completion.
The moves counter increases for each successful drop onto the grid, including
repositioning a piece; rotations and unsuccessful drops do not count.

Enter a player name on the main menu. Completed puzzles are saved to a local
top 10 for each level and difficulty, ranked by fewest moves and then fastest
time. Results stay on the device; browser storage must be enabled for Web
results to persist.
