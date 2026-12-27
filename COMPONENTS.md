# Inferno component installations

The 19 branches below replay 298 source commits. Each branch overlays one component on its own pinned mainline tree. Checking out a branch gives a complete Inferno tree from the period. Master is unchanged. The graph shows installation points, with the original commit dates on the component side.

RE2’s first patch explicitly names the Mercurial base. For the other 18, the selected base is the last first-parent master commit available by the first source commit’s committer time, including directory-setup events. Those parents are estimates for integration. The archives do not establish that the authors used those exact checkouts.

| Branch in explorer | Commits | Mainline base | Installation |
|---|---:|---|---|
| [inferno-j2d](explorer.html#forks/google-code/inferno-j2d/default) | 3 | `bd2d0217cb` | `java` |
| [inferno-plugin](explorer.html#forks/google-code/inferno-plugin/trunk) | 4 | `fc305a9bae` | `appl/pi and plugin` |
| [inferno-scheme](explorer.html#forks/google-code/inferno-scheme/trunk) | 45 | `80d37f0354` | `appl/scheme` |
| [inferno-spki](explorer.html#forks/google-code/inferno-spki/trunk) | 42 | `d512a949c6` | `appl, dis, module, man and companion tools` |
| [owen](explorer.html#forks/inferno-os/owen/master) | 5 | `bf712df188` | `appl/cmd/owen, dis/owen, grid and supporting files` |
| [inferno-cjson](explorer.html#forks/powerman/inferno-cjson/master) | 22 | `e298470b5d` | `libinterp, module and Linux build` |
| [inferno-contrib-growing](explorer.html#forks/powerman/inferno-contrib-growing/master) | 21 | `ec1969577f` | `opt/powerman/growing/` |
| [inferno-contrib-hashtable](explorer.html#forks/powerman/inferno-contrib-hashtable/master) | 13 | `5d1ea71a9f` | `opt/powerman/hashtable/` |
| [inferno-contrib-iobuf](explorer.html#forks/powerman/inferno-contrib-iobuf/master) | 25 | `d728e3107d` | `opt/powerman/iobuf/` |
| [inferno-contrib-logger](explorer.html#forks/powerman/inferno-contrib-logger/master) | 13 | `d0e1d143ef` | `opt/powerman/logger/` |
| [inferno-contrib-register](explorer.html#forks/powerman/inferno-contrib-register/master) | 6 | `d728e3107d` | `opt/powerman/register/` |
| [inferno-contrib-regmonitor](explorer.html#forks/powerman/inferno-contrib-regmonitor/master) | 7 | `d0e1d143ef` | `opt/powerman/regmonitor/` |
| [inferno-contrib-retrymount](explorer.html#forks/powerman/inferno-contrib-retrymount/master) | 9 | `d0e1d143ef` | `opt/powerman/retrymount/` |
| [inferno-contrib-tap](explorer.html#forks/powerman/inferno-contrib-tap/master) | 13 | `d0e1d143ef` | `opt/powerman/tap/` |
| [inferno-contrib-watchdog](explorer.html#forks/powerman/inferno-contrib-watchdog/master) | 4 | `d728e3107d` | `opt/powerman/watchdog/` |
| [inferno-opt-mkfiles](explorer.html#forks/powerman/inferno-opt-mkfiles/master) | 4 | `4c570e7afc` | `opt/mkfiles/` |
| [inferno-opt-setup](explorer.html#forks/powerman/inferno-opt-setup/master) | 3 | `4c570e7afc` | `opt/setup/` |
| [inferno-opt-skel](explorer.html#forks/powerman/inferno-opt-skel/master) | 4 | `4c570e7afc` | `opt/skel/` |
| [inferno-re2](explorer.html#forks/powerman/inferno-re2/master) | 55 | `d0e1d143ef` | `libinterp, libre2wrap, module and Linux build` |

## Installation choices

- **Owen** explicitly calls for copying the project into the root. Its INSTALL, Notes and README.md live under `doc/owen/` to protect the OS instructions. All 36 shared paths, including monitor icons and `lib/sh/owen`, already match at the selected base.
- **SPKI** updates the existing implementation. The combined section 4 manual index keeps upstream entries such as vacfs. The Plan 9 and plan9port companion sources remain under `9/` and `p9p/`.
- **Scheme** initially uploaded loose files, then added identical copies in `appl/scheme/` and removed the originals. All three stages use the intended location. The resulting empty diffs preserve the original events.
- **J2D** uses `../mkconfig` from `java/mkfile`. Its TODO records unfinished work on Java class support.
- **Browser plugin** keeps the Limbo sources at `appl/pi/`. The rest of the distribution, including its NOTICE, prototype filesystem, Internet Explorer adapter and license, stays together in `plugin/`. The last source message describes the build as incomplete.
- **Powerman packages** use their documented system-wide /opt directories. Each package retains its own mkfiles and layout. Dependencies such as other /opt packages may require separate installation.

## Native drivers

The Linux registration edits are already applied. Do not rerun the included patch scripts on these branches. Third-party dependencies and toolchain compatibility remain the responsibility of the original builds. No build or runtime certification is implied.

The RE2 diff in `c7c7c10038` identifies Mercurial `d07fcec5578b`, revision 404 in the [Google Code crosswalk](legacy-crosswalk.tsv). The original patch applies cleanly across five files in `d0e1d143ef`. A later patch refresh targets the March 2011 tree. The replay preserves the refreshed file but continues using the original registration on the fixed 2010 tree until the Perl installer takes over. The CJSON installer uses pattern matching and identifies no revision.

The [replay](components.py) applies only pinned installer versions to temporary copies of the selected build inputs. Native package README.md and .hgignore files are kept under `src/cjson/` or `src/re2/`. The original installer instructions describe a standalone checkout.

## Independent projects and provenance

[Caerwyn’s labs](explorer.html#forks/caerwynj/inferno-lab/master) remain a standalone notebook. The Google Code lab tip is an ancestor on that same line. David Boddie’s [packager](explorer.html#forks/dboddie/limbo-packager/master), [Limbo examples](explorer.html#forks/dboddie/limbo-programs/master) and [Qt bridge](explorer.html#forks/dboddie/limbo-qt-bridge/master) each retain their own visible roots and original layouts.

[Original tips and bases](components.json) and the [commit mapping](mapping.json) connect the source IDs to the integrated snapshots. Migration retains the previous tips locally under `refs/backups/components/<branch>`. Replay preserves the original message with an appended explanation at each root and the RE2 context change. All source author and committer fields are retained.
