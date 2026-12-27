# How to read the omissions

Of 1124 remote heads, 661 were left out of the public branch list. Together they reach 2503 original commit IDs outside the selected histories. This counts IDs, including rewritten equivalents. Every original ref remains local. [Aliases](aliases.json) account for duplicate heads and sources represented by reconstructions.

The two Infernode repositories advertised 673 heads. Hundreds record individual fixes, repeated generated test campaigns, store assets, instrumentation or successive stages of the same feature. The collection follows the main development lines and keeps examples of distinct work including Raspberry Pi 5, Bluetooth, cellular support, 9vm, amd64, multiple VMs and JavaScript. Some unmerged ideas survive only in the originals. The choices below are editorial and use branch families and ancestry. They are not individual code reviews.

## Color evidence

Red follows the six supplied heavy-use classifications from the first evidenced or inferred fork-specific series. Infernode has explicit Claude credits at 60e10379c4. Dinsmoor starts with agent documentation in 703dc4c94a, with explicit credits by 4e6a7c5077. For npe9 the July boundary 68b6e77514 is approximate, preceding extensive explicit credits in August. Nobuyuki has credits in e94a675faa. For pahihu the December LP64 series beginning 443e0173f2 is a low-confidence estimate. The January compiler fixes are unclassified. DIDIer5454 credits AI for the device in the README. Its red marker flags a new AI-assisted experiment with no earlier independent track record. The proportion is unknown.

Orange indicates explicit assistance in established lineages, with extent and human review unverified. First-parent propagation keeps side merges from automatically recoloring an upstream line. Author names and trailers supply markers, with manual boundaries as above. Neutral includes unknown cases. See [transition commits](ai-boundaries.txt).

## Omitted heads

Counts below overlap between groups. “Covered” checks exact reachability in the selected commit graph. A separate tip outside it can still have equivalent or squashed changes.

### Agent task branch

Named agent workspace, omitted in favor of project and feature branches in the same repository. 11 heads and 1860 outside commit IDs.

Ref | Original tip | Coverage
---|---|---
EchoCog-inferno-os/copilot/fix-build-docker-image | ec513cd261b6 | Covered
EchoCog-inferno-os/copilot/fix-build-docker-image-job | 70b0e91e9aa5 | Covered
EchoCog-inferno-os/copilot/fix-build-docker-image-job-again | 2dce5102ad3d | Covered
EchoCog-inferno-os/cursor/accessible-bootable-6d01 | de0ec886ec09 | Separate tip
EchoCog-inferno-os/cursor/setup-dev-environment-9ad4 | 7a666dacb40d | Separate tip
EchoCog-inferno-os/devin/1779085772-verify-env | 85682bcc6877 | Covered
EchoCog-inferno-os/devin/1779815627-cluster-deployment-infra | a5a45be90882 | Separate tip
EchoCog-inferno-os/devin/1787835645.39798-inferno-agent-skills | 4ec4794f4558 | Covered
bhgv-Inferno-OS-bhgv/codex/native64-ci-recovery | 58e18dfcc82f | Separate tip
sphynkx-inferno64ng/copilot/ic03-add-keyboard-modifier-support | 40469b2e83f2 | Separate tip
sphynkx-inferno64ng/copilot/ic03-research-text-field-unification | 249f902d1915 | Separate tip
### Infernode task series

Task or intermediate branch outside the selected technical lines. Compare the two Infernode master branches and selected subsystem tips. 647 heads and 640 outside commit IDs.

Ref | Original tip | Coverage
---|---|---
infernode-os-infernode/analytics | 2f58b5a8d059 | Separate tip
infernode-os-infernode/bench/crossbench | 70305c6dd5e4 | Covered
infernode-os-infernode/bench/pi3-soak-1107 | 2a483ac08b67 | Covered
infernode-os-infernode/bench/pi5-bt1201b | 423fe800c1d0 | Separate tip
infernode-os-infernode/bench/pi5-hosted | 38981c33e8c7 | Covered
infernode-os-infernode/ci/mount-flags | 383a956e3a74 | Covered
infernode-os-infernode/ci/release-macos-headless-arm64-14 | 7e3da7a2028e | Covered
infernode-os-infernode/claude/admiring-allen-4yuz6n | ef402fff0733 | Covered
infernode-os-infernode/claude/admiring-fermi-c5t49x | 68554aec3489 | Covered
infernode-os-infernode/claude/affectionate-hypatia-xx26lu | cfee749738b0 | Covered
infernode-os-infernode/claude/amazing-bell-a7ilrx | 26511a35cffa | Separate tip
infernode-os-infernode/claude/amazing-goodall-w4MhS | 77eaad5c7cf0 | Separate tip
infernode-os-infernode/claude/awesome-babbage-0sde2k | c9480ad6e5cd | Covered
infernode-os-infernode/claude/bare-metal-pi-drivers-0ihhi0 | 24f47be0281d | Separate tip
infernode-os-infernode/claude/beautiful-lamport-xr56lu | b9ac142025f3 | Separate tip
infernode-os-infernode/claude/bold-fermat-md0yrg | 2f2dedf02c15 | Separate tip
infernode-os-infernode/claude/bold-turing-qls96e | c17daccdaf6a | Covered
infernode-os-infernode/claude/brave-albattani-n1lk41 | 96f37fe312d9 | Separate tip
infernode-os-infernode/claude/busy-curie-qvx01z | 2e407c306345 | Separate tip
infernode-os-infernode/claude/charming-bell-oe3y7h | 35392079b5f0 | Covered
infernode-os-infernode/claude/cnsa-boot-17975697853314 | 279fedef4eaf | Covered
infernode-os-infernode/claude/compassionate-carson-j3rt0v | f95033dce3b6 | Covered
infernode-os-infernode/claude/compassionate-ride-miy9mx | db4ed84e3f81 | Covered
infernode-os-infernode/claude/confident-euler-wdmmgs | 3847defe11f4 | Covered
infernode-os-infernode/claude/confident-wozniak-vr1eg7 | bd10f013049e | Separate tip
infernode-os-infernode/claude/cool-carson-qppvm0 | 464a7b434141 | Covered
infernode-os-infernode/claude/debugfs-crash-stop | d66ec50207ea | Covered
infernode-os-infernode/claude/determined-euler-gxq8qd | fccb9fab06e8 | Covered
infernode-os-infernode/claude/dp9ik-9front | b7f84a3c0004 | Covered
infernode-os-infernode/claude/dreamy-shannon-cy2xko | 207e066849d7 | Separate tip
infernode-os-infernode/claude/eager-clarke-kpx9ms | ea87ebbbd5e5 | Separate tip
infernode-os-infernode/claude/ecstatic-ptolemy-sufrxu | fcf22c740ea6 | Separate tip
infernode-os-infernode/claude/eloquent-feynman-0kf7x8 | caa5cea6cf01 | Covered
infernode-os-infernode/claude/eloquent-franklin-0jdqj8 | c338ee4285de | Covered
infernode-os-infernode/claude/epic-allen-8hluqw | 80c6e77365ad | Separate tip
infernode-os-infernode/claude/fervent-wright-p79cuk | 3e055f6b8bf5 | Separate tip
infernode-os-infernode/claude/festive-wright-5k8bs2 | 277628af3898 | Covered
infernode-os-infernode/claude/fix-chmod-unreadable | 77a2eca49f0a | Covered
infernode-os-infernode/claude/fix-dialog-strip | 647f5b45a85c | Covered
infernode-os-infernode/claude/fix-editor-unsaved | f8955b8df533 | Covered
infernode-os-infernode/claude/fix-hangup-socket | c16c8af26e3e | Covered
infernode-os-infernode/claude/fix-image-pool-chunks | 7eeb6ec158e4 | Covered
infernode-os-infernode/claude/fix-lockfs | 202a32191d60 | Covered
infernode-os-infernode/claude/fix-lucifer-zone | 94c54d35954f | Covered
infernode-os-infernode/claude/fix-man-pages | 52025e6ab035 | Covered
infernode-os-infernode/claude/fix-matrix-module | 676801f52c52 | Covered
infernode-os-infernode/claude/fix-pdf-bigglyph | f1537c365ed8 | Covered
infernode-os-infernode/claude/fix-ssl-doublefree | 8a0019e7c634 | Covered
infernode-os-infernode/claude/fix-stat-mode | 28350bafa92d | Covered
infernode-os-infernode/claude/fix-stray-interrupt | a7333682f3f1 | Covered
infernode-os-infernode/claude/fix-tk-get | 6d018c9598cb | Covered
infernode-os-infernode/claude/fix-union-lock | 86d35cfaf07d | Covered
infernode-os-infernode/claude/fix-url-colon | 5c24f3fb84fa | Covered
infernode-os-infernode/claude/fix-view | 0bd711f1f9d9 | Covered
infernode-os-infernode/claude/fix-wallet-network | 27bfe853862b | Covered
infernode-os-infernode/claude/focused-bohr-4kxfsj | 4b4905ad2291 | Separate tip
infernode-os-infernode/claude/friendly-gauss-scsr2g | 1bfc44b3549c | Covered
infernode-os-infernode/claude/fuzz-9660srv | 27b968d774ee | Covered
infernode-os-infernode/claude/fuzz-ar | 8a026882ea5f | Covered
infernode-os-infernode/claude/fuzz-avif | ce5dababc7eb | Covered
infernode-os-infernode/claude/fuzz-brotli | df84313fe981 | Covered
infernode-os-infernode/claude/fuzz-bufio | 71b9819c435d | Covered
infernode-os-infernode/claude/fuzz-calc | e142c30368d9 | Covered
infernode-os-infernode/claude/fuzz-cmp | 25095449dbce | Covered
infernode-os-infernode/claude/fuzz-comm | fa9826da7b08 | Covered
infernode-os-infernode/claude/fuzz-crypt | ba295ce95d4a | Covered
infernode-os-infernode/claude/fuzz-daytime | 3af44d4e3801 | Covered
infernode-os-infernode/claude/fuzz-dd | 84ab201f9c53 | Covered
infernode-os-infernode/claude/fuzz-deb | a2eac4d50226 | Covered
infernode-os-infernode/claude/fuzz-dialog | 536f0f125286 | Covered
infernode-os-infernode/claude/fuzz-dis | 041d5ee53898 | Covered
infernode-os-infernode/claude/fuzz-docs-ed | cca2d8253b8c | Covered
infernode-os-infernode/claude/fuzz-dossrv | fd61d51bd991 | Covered
infernode-os-infernode/claude/fuzz-ed | 44f2970aba22 | Covered
infernode-os-infernode/claude/fuzz-edit | fbc2c3239a75 | Covered
infernode-os-infernode/claude/fuzz-edit-command | 356c670a6f59 | Covered
infernode-os-infernode/claude/fuzz-filepat | f950cef4a4c5 | Covered
infernode-os-infernode/claude/fuzz-fonts | f7ac624334e7 | Covered
infernode-os-infernode/claude/fuzz-formats | 3872c2e2313b | Covered
infernode-os-infernode/claude/fuzz-fs-bundle | bee498075f15 | Covered
infernode-os-infernode/claude/fuzz-gefs | bd2a993ef42f | Covered
infernode-os-infernode/claude/fuzz-gif | c91603ff4b7e | Covered
infernode-os-infernode/claude/fuzz-grep | afbc6823636a | Covered
infernode-os-infernode/claude/fuzz-install | f59caa961eb0 | Covered
infernode-os-infernode/claude/fuzz-keyring | 159208aa7f2e | Covered
infernode-os-infernode/claude/fuzz-kfs | 5a2731056123 | Covered
infernode-os-infernode/claude/fuzz-listen | 79c90b49bd02 | Covered
infernode-os-infernode/claude/fuzz-localcron | fd5127b92bc0 | Covered
infernode-os-infernode/claude/fuzz-mailparse | 4865262f9a73 | Covered
infernode-os-infernode/claude/fuzz-memfs | b228e8cd8c43 | Covered
infernode-os-infernode/claude/fuzz-mv | 28fba1336581 | Covered
infernode-os-infernode/claude/fuzz-os | cbe9b081abd8 | Covered
infernode-os-infernode/claude/fuzz-page | fa5678c03094 | Covered
infernode-os-infernode/claude/fuzz-pipefs | b5b33e4110ad | Covered
infernode-os-infernode/claude/fuzz-png | 8f713b336bf9 | Covered
infernode-os-infernode/claude/fuzz-presrender | 61f7361d1785 | Covered
infernode-os-infernode/claude/fuzz-rm | 53a4504f25ee | Covered
infernode-os-infernode/claude/fuzz-road | 4a0f57480392 | Covered
infernode-os-infernode/claude/fuzz-sam | 01dda25d7d73 | Covered
infernode-os-infernode/claude/fuzz-scene | ad91dd0951f1 | Covered
infernode-os-infernode/claude/fuzz-scenefs | 60916bafff14 | Covered
infernode-os-infernode/claude/fuzz-sed | 3d0e6a03a85d | Covered
infernode-os-infernode/claude/fuzz-servers | 00a5d406d1d9 | Covered
infernode-os-infernode/claude/fuzz-settings | 1e1d2933370e | Covered
infernode-os-infernode/claude/fuzz-sexprs | faa5bf4f4e52 | Covered
infernode-os-infernode/claude/fuzz-sh-quote | 00a2edc81701 | Covered
infernode-os-infernode/claude/fuzz-sh-std | 4318ce81df90 | Covered
infernode-os-infernode/claude/fuzz-tarfs | 7fc197bb22d7 | Covered
infernode-os-infernode/claude/fuzz-trfs | fafbad4440b1 | Covered
infernode-os-infernode/claude/fuzz-units | fb96f6160bce | Covered
infernode-os-infernode/claude/fuzz-vid9p | faf82cee6ee7 | Covered
infernode-os-infernode/claude/fuzz-view | 5baf1102cff1 | Covered
infernode-os-infernode/claude/fuzz-wc | c7ba2973cabe | Covered
infernode-os-infernode/claude/fuzz-wm | 9cbee963b1b2 | Covered
infernode-os-infernode/claude/fuzz-wmshell | 7924cb5d06cd | Covered
infernode-os-infernode/claude/fuzz-xml | 3dfb34507d42 | Covered
infernode-os-infernode/claude/gallant-cerf-3daqed | 8042783f3cb9 | Separate tip
infernode-os-infernode/claude/gallant-heisenberg-1x4cro | 6e1cac23cfa9 | Separate tip
infernode-os-infernode/claude/gifted-euler-1g55xi | fa6f4f1782ed | Covered
infernode-os-infernode/claude/github-issues-triage-806w4b | 79e212b4905d | Separate tip
infernode-os-infernode/claude/gracious-davinci-yc8rm6 | 2d7ce921dfea | Covered
infernode-os-infernode/claude/gracious-shannon-ijldbn | ef1e03df491c | Covered
infernode-os-infernode/claude/happy-hawking-ezephb | e0b159fb9af0 | Separate tip
infernode-os-infernode/claude/happy-hopper-kupe14 | 0a600acf178c | Separate tip
infernode-os-infernode/claude/happy-maxwell-n3wbo6 | 62ce2a6ac541 | Covered
infernode-os-infernode/claude/inferno-raspberry-pi-bare-metal-x5vdpo | 9615f3298bef | Separate tip
infernode-os-infernode/claude/infernode-code-signing-733bms | 6f2a981f042a | Separate tip
infernode-os-infernode/claude/infernode-jira-tickets-JPeHW | b5aec1156eb0 | Separate tip
infernode-os-infernode/claude/infernode-multiplexed-video-CXlxj | 908dc2bbbf27 | Separate tip
infernode-os-infernode/claude/infr-318-mistral-harness-fixes | 709b1b3db955 | Separate tip
infernode-os-infernode/claude/intelligent-hamilton-1eqjvk | a47cbc6d4edb | Separate tip
infernode-os-infernode/claude/intelligent-ramanujan-9i6xxy | 5dbc5ff30d70 | Separate tip
infernode-os-infernode/claude/ios-app-store | f55bcdb7f74b | Covered
infernode-os-infernode/claude/kind-dijkstra-luw6cm | 70786f0f4723 | Separate tip
infernode-os-infernode/claude/kind-dirac-dkv82s | 09cacb4d8e08 | Covered
infernode-os-infernode/claude/laughing-mccarthy-08md4d | ef65d4a68328 | Covered
infernode-os-infernode/claude/linux-fido2-support | ae1eaabc4f8f | Separate tip
infernode-os-infernode/claude/loving-ptolemy-9i40i5 | 06ddddfa6812 | Covered
infernode-os-infernode/claude/lucid-heisenberg-8v6z4z | 0dde27fe2f4f | Separate tip
infernode-os-infernode/claude/macos-gui-split | 0dc6b835109b | Covered
infernode-os-infernode/claude/magical-curie-g6b4em | 97beab3c631e | Covered
infernode-os-infernode/claude/magical-faraday-utpa0q | 9a32f5a1c536 | Covered
infernode-os-infernode/claude/mail-calendar-integrations-status-h4ttV | 7165093f0252 | Separate tip
infernode-os-infernode/claude/mobile-no-cli-backends | 4c85102ba71e | Covered
infernode-os-infernode/claude/modest-goldberg-sw50id | c3311b28d4da | Separate tip
infernode-os-infernode/claude/nice-darwin-futjvf | 0f25367b68d4 | Separate tip
infernode-os-infernode/claude/nice-gauss-ter1xw | 6683c106b394 | Separate tip
infernode-os-infernode/claude/nice-newton-a9djth | d4be11b45c96 | Covered
infernode-os-infernode/claude/nifty-brown-473cbx | dc382d73c2ac | Covered
infernode-os-infernode/claude/openClaw-gap-analysis-NiyeY | dc4c0f6aff8e | Separate tip
infernode-os-infernode/claude/osk-logon-pi | c53a057befe1 | Covered
infernode-os-infernode/claude/osk-phone-labels | 2bf0c651de95 | Covered
infernode-os-infernode/claude/peaceful-franklin-tzu40v | ae91d9b0e936 | Separate tip
infernode-os-infernode/claude/pensive-albattani-2bjytx | cd4dce052ead | Covered
infernode-os-infernode/claude/pensive-cori-oi5h6d | 79ae4d0d60d9 | Separate tip
infernode-os-infernode/claude/pensive-mccarthy-1ghjyf | aa950368c8bc | Covered
infernode-os-infernode/claude/pi-3b-zero-2w-benchmarks-fvi8qt | 6fcb4f281b5c | Covered
infernode-os-infernode/claude/play-demo-video | a8ea1707844d | Covered
infernode-os-infernode/claude/pr-conflict-resolution-8C5wY | 90f4f1bc01a8 | Separate tip
infernode-os-infernode/claude/practical-knuth-akzyzr | 97a50df2b93c | Covered
infernode-os-infernode/claude/quirky-goodall-fjoskb | e60aa0c334eb | Separate tip
infernode-os-infernode/claude/quirky-ptolemy-h5flyf | 4962e5bb47e6 | Separate tip
infernode-os-infernode/claude/readme-register-zero2w | aafbd8b84de4 | Covered
infernode-os-infernode/claude/reconsider-tk-infernode-3POCa | 7e094448e713 | Separate tip
infernode-os-infernode/claude/relaxed-dirac-qtlr1k | c03e0bcf50d4 | Covered
infernode-os-infernode/claude/scrub-hellaphone-signing-id | 48cb158fee1d | Separate tip
infernode-os-infernode/claude/sdrfs-live-fixes | 5d3284901244 | Covered
infernode-os-infernode/claude/search-todos-create-jira-rX1nn | 4855ce724c43 | Separate tip
infernode-os-infernode/claude/secstore-cnsa-migrate | d51bd5c4b94e | Covered
infernode-os-infernode/claude/sharp-brown-uucaux | 9e613d9b2df6 | Separate tip
infernode-os-infernode/claude/sharp-gates-2f1j3k | fbc3f4e15905 | Separate tip
infernode-os-infernode/claude/sharp-rubin-x7q6j9 | 70ca92ddb695 | Covered
infernode-os-infernode/claude/sleepy-bardeen-bnbkua | 9a1a0cd58ed8 | Separate tip
infernode-os-infernode/claude/spec-driven-development-v9w85u | 92d0e2bcdcc0 | Separate tip
infernode-os-infernode/claude/stoic-franklin-djoe8d | 6db26393d6ba | Separate tip
infernode-os-infernode/claude/sweet-davinci-gq4kd7 | 9635ab2eeff1 | Separate tip
infernode-os-infernode/claude/trusting-davinci-pubnvt | 39f129c6a384 | Separate tip
infernode-os-infernode/claude/trusting-keller-rke4vw | 4d5566e55ec5 | Covered
infernode-os-infernode/claude/upbeat-allen-uc5foi | 87069f9c0d32 | Separate tip
infernode-os-infernode/claude/upbeat-wozniak-638rbw | 04090efe94a8 | Separate tip
infernode-os-infernode/claude/vibrant-noether-xh0i28 | 3f19d5167f91 | Separate tip
infernode-os-infernode/claude/vibrant-wright-wqz4e6 | 97e1fa3b52b4 | Covered
infernode-os-infernode/claude/vigilant-fermat-dio5do | e92f94a3139f | Separate tip
infernode-os-infernode/claude/wonderful-faraday-ju391o | 3124fbd93359 | Separate tip
infernode-os-infernode/claude/wonderful-hawking-fperdx | 06a082b0f669 | Covered
infernode-os-infernode/claude/xenith-agent-grind | f3cedaad6ca8 | Covered
infernode-os-infernode/claude/youthful-cannon-yumhka | 09d5aefa6683 | Separate tip
infernode-os-infernode/claude/youthful-gauss-awd23h | a24bdcc6c1e4 | Separate tip
infernode-os-infernode/claude/zealous-knuth-0jmfrq | 5586f4c35da7 | Separate tip
infernode-os-infernode/dependabot/github_actions/codeql-action-9bb51a497a | 9572c9ddd6a5 | Covered
infernode-os-infernode/dependabot/github_actions/codeql-action-dbaa36458d | 86962de44003 | Covered
infernode-os-infernode/dependabot/github_actions/sigstore/cosign-installer-4.1.3 | 00378921c451 | Covered
infernode-os-infernode/dependabot/pip/tools/claude-gate/aiohttp-3.14.5 | 9d261ee3e625 | Covered
infernode-os-infernode/dependabot/pip/tools/claude-gate/claude-agent-sdk-0.2.179 | 9e3ea6d8fcb5 | Covered
infernode-os-infernode/dependabot/pip/tools/claude-gate/claude-agent-sdk-0.2.190 | 6975daee8ff0 | Covered
infernode-os-infernode/diag/heapaudit-1107 | 6149f40ed5bf | Separate tip
infernode-os-infernode/diag/strdup-tag | 7840d161ccbc | Separate tip
infernode-os-infernode/diag/tcp-reset-1108 | 69b747a4d9f9 | Separate tip
infernode-os-infernode/docs/camera-register-comments | 5149f1b6bb2c | Covered
infernode-os-infernode/docs/camera-test-video | 57edc2d644ee | Covered
infernode-os-infernode/docs/changelog-1132-1150 | 5095bbdf0fe6 | Covered
infernode-os-infernode/docs/changelog-catch-up | adffd01f316c | Separate tip
infernode-os-infernode/docs/charon-multivm | fbdcb87a13ca | Covered
infernode-os-infernode/docs/compose-first | 80cf76dbe1f3 | Separate tip
infernode-os-infernode/docs/compose-first-requirements | 40089e6f392f | Covered
infernode-os-infernode/docs/composition-space-time | 9eff99b5bd6e | Covered
infernode-os-infernode/docs/core-limits | 32f1f10dbebb | Separate tip
infernode-os-infernode/docs/ct-timing-pi4 | e63a31a43039 | Covered
infernode-os-infernode/docs/device-letters-after-moves | d147d1b916d5 | Separate tip
infernode-os-infernode/docs/imx708-provenance | a1c22d6efd84 | Separate tip
infernode-os-infernode/docs/overview-refresh-nov-2026 | 99fd53e3f4f6 | Covered
infernode-os-infernode/docs/phone-peer-ios-lock | e7cf1ed8fe57 | Covered
infernode-os-infernode/docs/pi5-idle-client | f00f434b4b95 | Covered
infernode-os-infernode/docs/pi5-record | 757c99d76a6a | Covered
infernode-os-infernode/docs/readme-refresh | 59021932e97c | Separate tip
infernode-os-infernode/docs/security-support-period | b0069d4a3df1 | Covered
infernode-os-infernode/exp/loss-injection | b7e3ddcd0493 | Covered
infernode-os-infernode/exp/sdg-video | bf143c6f49f1 | Separate tip
infernode-os-infernode/feat/aa-geometry | e585846ec852 | Separate tip
infernode-os-infernode/feat/agent-none | 82f1b5350bdd | Covered
infernode-os-infernode/feat/assistant-mail-calendar | 37821e8bc2ca | Covered
infernode-os-infernode/feat/audiostat | da415915b484 | Covered
infernode-os-infernode/feat/bridges | 0d0f9a21b21b | Separate tip
infernode-os-infernode/feat/bridges-packaging | f9ad5e880303 | Separate tip
infernode-os-infernode/feat/bt-hci-transport-2 | 9117bb65c8af | Covered
infernode-os-infernode/feat/bt-le-coc | e3bfb93c9821 | Separate tip
infernode-os-infernode/feat/bt9p-pagescan-default | 16b0979ecee2 | Covered
infernode-os-infernode/feat/camera-usp | 89a77f2e9096 | Covered
infernode-os-infernode/feat/camsrv-live-rotate | 9560058ccef4 | Covered
infernode-os-infernode/feat/camsrv-ndvi | 90ff33dbedad | Covered
infernode-os-infernode/feat/camsrv-shading | eea3f034f3bc | Covered
infernode-os-infernode/feat/camsrv-wb | 86026cd49335 | Covered
infernode-os-infernode/feat/claude-gate-campaign | 494534db9811 | Covered
infernode-os-infernode/feat/cnsa-login | d36325a5749a | Covered
infernode-os-infernode/feat/connector-oauth | bcf3cf97286a | Covered
infernode-os-infernode/feat/ctr-drbg | ae8600c4e24e | Covered
infernode-os-infernode/feat/dit | d74ea8e547ae | Covered
infernode-os-infernode/feat/draw-warp | b4477964bd24 | Covered
infernode-os-infernode/feat/hci-hangup | 1deadf0dc380 | Covered
infernode-os-infernode/feat/i420tojpg | cfd3a64e6e89 | Covered
infernode-os-infernode/feat/layers-class-colours | c12e87294b78 | Covered
infernode-os-infernode/feat/legacy-given | f5fe26b3c21a | Covered
infernode-os-infernode/feat/legacy-given-master | 0c285255ac50 | Covered
infernode-os-infernode/feat/matrix-env | 6f4633320996 | Separate tip
infernode-os-infernode/feat/matrix-picker-menu | 6d8537eea9b9 | Separate tip
infernode-os-infernode/feat/matrix-skill-grind | 6cee05fb3da1 | Separate tip
infernode-os-infernode/feat/ns-topology | f67384ed034e | Covered
infernode-os-infernode/feat/phase2b1-sdl3-activity | b296f54925fb | Separate tip
infernode-os-infernode/feat/pi5-hdmi-audio | 26428d03a425 | Covered
infernode-os-infernode/feat/pi5-uart10-input | 3dd9b16f1675 | Separate tip
infernode-os-infernode/feat/rcpu-graphics | 6bdea0786284 | Covered
infernode-os-infernode/feat/rcpu-notes | 56c1b929f7b2 | Covered
infernode-os-infernode/feat/setup-greeting-file | 66e660df237c | Separate tip
infernode-os-infernode/feat/slack9p | e35a8e55ba5d | Covered
infernode-os-infernode/feat/soak-fs-video | 397c85de056a | Covered
infernode-os-infernode/feat/soak-hci | cfb732f7e69d | Separate tip
infernode-os-infernode/feat/ssl-gcm | 0d09e66a4f9d | Covered
infernode-os-infernode/feat/styxbrick | b66d0f2944ca | Covered
infernode-os-infernode/feat/styxbrick-sdg | 9f8dacc1b2ca | Separate tip
infernode-os-infernode/feat/styxbrick-tls | 92586c27a271 | Separate tip
infernode-os-infernode/feat/usb-driver-ns | 3c4f208740ec | Separate tip
infernode-os-infernode/feat/veltro-harness | b4c314d8ebdf | Covered
infernode-os-infernode/feat/veltro-phone-gaps | b1382e0c4227 | Separate tip
infernode-os-infernode/feat/vid9p-replay | d7b7196d1df7 | Covered
infernode-os-infernode/feat/video-jpeg | 549c22db060a | Covered
infernode-os-infernode/feat/windows-voice | dd0662c499d5 | Separate tip
infernode-os-infernode/feat/wm-camera-menu | b031c0b01fae | Separate tip
infernode-os-infernode/fix/acme-xenith-win-sam-sweep | 12e2940cd07b | Covered
infernode-os-infernode/fix/agent-harness-cnsamode | 36c8233f6a84 | Separate tip
infernode-os-infernode/fix/agent-harness-grind-2 | d813aea808c4 | Covered
infernode-os-infernode/fix/agent-readonly-nested | a80cef0972b9 | Covered
infernode-os-infernode/fix/announced-socket-hangup | 829442928ba0 | Separate tip
infernode-os-infernode/fix/arm64-clock-drift | 3517fc06eac7 | Covered
infernode-os-infernode/fix/audio-32k | 5637cb1abfc9 | Covered
infernode-os-infernode/fix/board-fonts | 266b922bb042 | Covered
infernode-os-infernode/fix/bt-le-peer | cd043a215863 | Covered
infernode-os-infernode/fix/bt-pagescan | 43179e0f659d | Covered
infernode-os-infernode/fix/camera-live-edge | cb97a6365352 | Covered
infernode-os-infernode/fix/charon-srcset-sizes | 2a88330a2fdf | Covered
infernode-os-infernode/fix/chat-logging-and-hello-meltdown | 991e2f7ed70c | Separate tip
infernode-os-infernode/fix/claude-gate-compaction | cd14b61be73f | Covered
infernode-os-infernode/fix/confined-ns-built | cf23a1512a3b | Covered
infernode-os-infernode/fix/devfs-rename-settle | 18b41c954663 | Covered
infernode-os-infernode/fix/device-files-namespace | e618c2ef2c70 | Covered
infernode-os-infernode/fix/devprog-read-ownfds | f6cd7a8c593c | Covered
infernode-os-infernode/fix/dns-answer-test-order | 76472c0db3f9 | Covered
infernode-os-infernode/fix/dossrv-cache | 0985aaa09fe7 | Covered
infernode-os-infernode/fix/draw-local-release | c1425b5d7c0e | Separate tip
infernode-os-infernode/fix/draw-ret-published-early | 3f053871d32c | Covered
infernode-os-infernode/fix/draw-sweep-holdvm | 0b005f4d4ffa | Separate tip
infernode-os-infernode/fix/emu-pool-gb | 454e48277642 | Covered
infernode-os-infernode/fix/ether-tx-carry-frame | ac4e68554ae5 | Covered
infernode-os-infernode/fix/fb-cursor-menu | 1d2274b4cea3 | Covered
infernode-os-infernode/fix/fuzzers-on-windows | ee33c6065720 | Covered
infernode-os-infernode/fix/fversion-msize | 5a4d9a8eeceb | Covered
infernode-os-infernode/fix/git-windows-filemode | 0c99568d05c3 | Covered
infernode-os-infernode/fix/gpio-gen-name | 1baf2718a690 | Covered
infernode-os-infernode/fix/hellaphone-phase0-bionic | b4c5fc3ca3f8 | Separate tip
infernode-os-infernode/fix/idle-gc-orphans | 3171311c2c1d | Covered
infernode-os-infernode/fix/infr-129-conv-nilguards-and-workspace | 7f2d5461f6bd | Separate tip
infernode-os-infernode/fix/infr-421-linux-fault-trace | cb2948856aac | Separate tip
infernode-os-infernode/fix/ipv6-reassembly-bounds | 413d98c23853 | Covered
infernode-os-infernode/fix/js-pow-rounding | 684a41da605c | Covered
infernode-os-infernode/fix/js-realm-lowmem | 632361e1806f | Covered
infernode-os-infernode/fix/js-shape-share | 8f96d2c5f6ff | Covered
infernode-os-infernode/fix/layers-test-watchers | d441c8f58044 | Covered
infernode-os-infernode/fix/libkern-word-copy | 30ae2c63bef9 | Covered
infernode-os-infernode/fix/listen-a-concurrent | 18c1bf72dcb3 | Covered
infernode-os-infernode/fix/listener-hardening | a6557edcee65 | Separate tip
infernode-os-infernode/fix/llm-gate-hint | 7503d5e8a160 | Covered
infernode-os-infernode/fix/llmsrv-context-window | 1c533d347099 | Separate tip
infernode-os-infernode/fix/loopback-queue | 7a98cb0670bc | Covered
infernode-os-infernode/fix/lucifer-app-ns | 8088871fc126 | Separate tip
infernode-os-infernode/fix/lucifer-fuzz-findings | 2ba05f6071ee | Covered
infernode-os-infernode/fix/lucifer-zone-cursor | 216432219688 | Covered
infernode-os-infernode/fix/macos-build-ndate-and-version-stamp | 2226e9dceec3 | Separate tip
infernode-os-infernode/fix/macos-ci-time | a67090a77dbb | Covered
infernode-os-infernode/fix/macos-headless-preflight | 45cdec5fa8a2 | Separate tip
infernode-os-infernode/fix/macos-suite-backstop-wikifs-trace | 6dfad8a987d6 | Covered
infernode-os-infernode/fix/master-green | 130081d3bf1d | Covered
infernode-os-infernode/fix/master-green-2 | 0633c65e6b3d | Covered
infernode-os-infernode/fix/mbox-interrupts-on | c0f80d1178a4 | Covered
infernode-os-infernode/fix/mermaid-flow-labels-edges | 22f4ea17392a | Covered
infernode-os-infernode/fix/mk-clean-builtin-tables | f9b18640860f | Covered
infernode-os-infernode/fix/mount-cmd-hangup | b9e74d36fb13 | Separate tip
infernode-os-infernode/fix/msg-response-flow | f1b4f7a8230b | Separate tip
infernode-os-infernode/fix/native-gc-epochs | 1924df46cc1b | Covered
infernode-os-infernode/fix/no-shared-keyring-key | a02079cca707 | Covered
infernode-os-infernode/fix/one-boot | 1c0819f040c7 | Covered
infernode-os-infernode/fix/phone-peer-fixes | beb0c7807830 | Covered
infernode-os-infernode/fix/pi3-bt-board-address | 5b663757e655 | Covered
infernode-os-infernode/fix/pi5-bt-uart-storm | 432d37fd72e3 | Covered
infernode-os-infernode/fix/pi5-camera-dirty-lines | 3d73329dc5d2 | Covered
infernode-os-infernode/fix/poolcompact-tail | 2e0143f06c2c | Covered
infernode-os-infernode/fix/prog-group-races | 735053c4dd84 | Separate tip
infernode-os-infernode/fix/redteam-p10 | 8e06b15b82ea | Covered
infernode-os-infernode/fix/registry-test-race | e223aa3bd9fc | Covered
infernode-os-infernode/fix/release-keychain-timeout | ea1b2180ef47 | Covered
infernode-os-infernode/fix/release-macos15-headless | 21dfba593c15 | Covered
infernode-os-infernode/fix/remap-strips | d29cf485e064 | Covered
infernode-os-infernode/fix/rp1-tx-full | 164926ccf722 | Separate tip
infernode-os-infernode/fix/rp1-tx-stall | 5c4738c668f2 | Covered
infernode-os-infernode/fix/sdg-lowordereph-macos | 24f5fc8afdc8 | Covered
infernode-os-infernode/fix/sdg-window | f5a6f8751515 | Covered
infernode-os-infernode/fix/sdr-readahead | 9d3d8ea6e7a5 | Covered
infernode-os-infernode/fix/settings-network | 8b95c4da3b49 | Covered
infernode-os-infernode/fix/sheetview-tall-deadline | 63e3a0287f6a | Covered
infernode-os-infernode/fix/shift-count | 6e1e523748db | Covered
infernode-os-infernode/fix/soak-btecho-end | 8d88d693f4b6 | Covered
infernode-os-infernode/fix/soak-connect-retry | c36a5f9d3fd5 | Covered
infernode-os-infernode/fix/soak-held-race | 8e7fc7feb152 | Covered
infernode-os-infernode/fix/soak-hold-once | c4716b8510bb | Separate tip
infernode-os-infernode/fix/soak-runs-quote | 852785a797f6 | Covered
infernode-os-infernode/fix/ssl-killed-call | 63a8da115266 | Covered
infernode-os-infernode/fix/strip-harmony-reasoning-leak | e9008f6534fe | Separate tip
infernode-os-infernode/fix/styxservers-msize | a925e090d4bc | Covered
infernode-os-infernode/fix/task-comma-delimited-args | 681f42436bf2 | Separate tip
infernode-os-infernode/fix/tcp-backoff-rearm | ab17b3641412 | Covered
infernode-os-infernode/fix/tcp-sack-loss | b93a1b88206d | Covered
infernode-os-infernode/fix/tcp-usable-underflow | ff9d0af5379a | Covered
infernode-os-infernode/fix/tk-edge-panelimages | a025909ef4d3 | Covered
infernode-os-infernode/fix/tls-no-exception | 290dcb1b9d8f | Covered
infernode-os-infernode/fix/usb-port-setup-retry | 6f325293aa88 | Separate tip
infernode-os-infernode/fix/veltro-audit-init-race | 0b2d575141e4 | Separate tip
infernode-os-infernode/fix/veltro-tool-results | 94be25fa4b9f | Separate tip
infernode-os-infernode/fix/visionfs-ctl-place | 70b10034b4dd | Covered
infernode-os-infernode/fix/wifi-address-message | 9eea85bb7872 | Covered
infernode-os-infernode/fix/wifi-autojoin | f71c75e43e17 | Covered
infernode-os-infernode/fix/wifi-rejoin-dhcp | eae3e286f6d5 | Covered
infernode-os-infernode/fix/wifi-rejoin-linkdown | c167c9cde500 | Separate tip
infernode-os-infernode/fix/wifi-supplicant-restart | b17962f7f3e4 | Covered
infernode-os-infernode/fix/wifi-supplicant-start | a41ba10d8cb4 | Separate tip
infernode-os-infernode/fix/windows-file-times | 2545b3449a4b | Covered
infernode-os-infernode/fix/windows-libdraw-badrect | ae0f81369cbe | Covered
infernode-os-infernode/fix/windows-package-dirs | c5d8af0ea059 | Covered
infernode-os-infernode/fix/windows-release-dlls | 05e557e7439a | Separate tip
infernode-os-infernode/fix/windows-tk | de9300946686 | Covered
infernode-os-infernode/fix/windows-vcruntime | bdd177b6fc3e | Covered
infernode-os-infernode/fix/windows-xenith | d9bd967cadb1 | Covered
infernode-os-infernode/fix/wm-theme-glyph-edges | 2980bf10f943 | Covered
infernode-os-infernode/fix/wmimport-lifetime | 4fbeac2f41d1 | Covered
infernode-os-infernode/fix/wpa-replay-reset | d2266b3edad4 | Covered
infernode-os-infernode/fix/xenith-stream-load | 965c3ec11d2b | Covered
infernode-os-infernode/fix/xhci-killed-stop | 840ea24d0d26 | Covered
infernode-os-infernode/fix/zero-wifi-powersave | 8a28b04011a9 | Covered
infernode-os-infernode/grind/veltro-charon-agent | 1e83f3a53531 | Separate tip
infernode-os-infernode/ios-store-screenshots | 1dff1f6d3126 | Separate tip
infernode-os-infernode/kernel/no-readonly-flag | dab5d9d163e9 | Covered
infernode-os-infernode/kernel/owner-ctl-board-ro | 1653f41f814f | Covered
infernode-os-infernode/pdfinn-patch-1 | c2435fc64931 | Covered
infernode-os-infernode/perf/9p-msize | f1c7d6c2b6cd | Covered
infernode-os-infernode/perf/aes-arm64 | 4a4b49654b05 | Covered
infernode-os-infernode/perf/feed-inflight | 7a5ca218ead0 | Covered
infernode-os-infernode/perf/ghash-pmull | a701e49fc3ea | Covered
infernode-os-infernode/perf/js-speed | ab58df862057 | Covered
infernode-os-infernode/perf/tcp-rtomin | 31ba5f90645c | Covered
infernode-os-infernode/play-review-video | cd320047f86e | Separate tip
infernode-os-infernode/probe/native-stall | 67fa0eb21cf7 | Separate tip
infernode-os-infernode/refactor/tls-groups | c08536c8865b | Separate tip
infernode-os-infernode/refactor/tls-sigs | 99ac174fc4ac | Separate tip
infernode-os-infernode/release/0.11.1 | f97ea0bdf7dd | Covered
infernode-os-infernode/release/changelog-next | 06ab128b080f | Covered
infernode-os-infernode/release/pi5-in-downloads | ec218a552349 | Covered
infernode-os-infernode/security/0.9.0-patch | 032c16932478 | Separate tip
infernode-os-infernode/security/gefs-hostile-media | 0cf9f395fd71 | Covered
infernode-os-infernode/security/namespace-path-grants | 3af861e78f35 | Separate tip
infernode-os-infernode/security/production-dis-fuzzer | 5af9cd8693fb | Separate tip
infernode-os-infernode/soak/keepbusy | 0e856d2521a5 | Separate tip
infernode-os-infernode/soak/pi5-release | be6aa0e01789 | Separate tip
infernode-os-infernode/soak/ride-out-outage | b55982b346bf | Covered
infernode-os-infernode/soak/throttled-tls-diag | 9eb14dd4fd9a | Covered
infernode-os-infernode/soak/zero-1203 | 6bf83020b26e | Separate tip
infernode-os-infernode/soak/zero-1206 | 67f310de0fab | Separate tip
infernode-os-infernode/soak/zero-service | 2bcf66936697 | Separate tip
infernode-os-infernode/stack/1475-base | 327e420698e0 | Covered
infernode-os-infernode/store/rpi-imager-wording | 5889b8fd8f8c | Covered
infernode-os-infernode/test/codex-oauth | aa715965e944 | Separate tip
infernode-os-infernode/test/disconnect-fuzz | 4fa3fcc14cd7 | Covered
infernode-os-infernode/test/msg-eval-bridge | 01e3f39ecbdb | Separate tip
infernode-os-infernode/test/piimage-card-settings | ac4aa41701eb | Covered
infernode-os-infernode/test/wifi-restart-regress | acfa09688dd6 | Covered
kiljoy001-infernode/amd64-cmds | d17cd326aa0d | Separate tip
kiljoy001-infernode/amd64-hostdis | 78355feeb2ca | Separate tip
kiljoy001-infernode/amd64-hostroot | f0060321206d | Separate tip
kiljoy001-infernode/amd64-hostscript | c6ef4be5471c | Separate tip
kiljoy001-infernode/amd64-ip | d9d8078ed6d8 | Covered
kiljoy001-infernode/amd64-jitshell | 47ead08089bb | Separate tip
kiljoy001-infernode/amd64-netirq | 600faa3b685f | Covered
kiljoy001-infernode/amd64-nictcp | d850086264a3 | Covered
kiljoy001-infernode/amd64-ramfs | 53c2ed08151d | Separate tip
kiljoy001-infernode/amd64-shell | 51ed3f0da2f3 | Covered
kiljoy001-infernode/amd64-trap | 7706bfb26916 | Covered
kiljoy001-infernode/analytics | db6859122ee0 | Separate tip
kiljoy001-infernode/bench/pi3-soak-1107 | 2a483ac08b67 | Covered
kiljoy001-infernode/ci/release-macos-headless-arm64-14 | 7e3da7a2028e | Covered
kiljoy001-infernode/claude/admiring-allen-4yuz6n | ef402fff0733 | Covered
kiljoy001-infernode/claude/admiring-fermi-c5t49x | 68554aec3489 | Covered
kiljoy001-infernode/claude/affectionate-hypatia-xx26lu | cfee749738b0 | Covered
kiljoy001-infernode/claude/amazing-goodall-w4MhS | 77eaad5c7cf0 | Separate tip
kiljoy001-infernode/claude/bare-metal-pi-drivers-0ihhi0 | 24f47be0281d | Separate tip
kiljoy001-infernode/claude/beautiful-lamport-xr56lu | b9ac142025f3 | Separate tip
kiljoy001-infernode/claude/bold-fermat-md0yrg | 2f2dedf02c15 | Separate tip
kiljoy001-infernode/claude/bold-turing-qls96e | c17daccdaf6a | Covered
kiljoy001-infernode/claude/brave-albattani-n1lk41 | 96f37fe312d9 | Separate tip
kiljoy001-infernode/claude/charming-bell-oe3y7h | 35392079b5f0 | Covered
kiljoy001-infernode/claude/compassionate-carson-j3rt0v | f95033dce3b6 | Covered
kiljoy001-infernode/claude/compassionate-ride-miy9mx | db4ed84e3f81 | Covered
kiljoy001-infernode/claude/confident-wozniak-vr1eg7 | bd10f013049e | Separate tip
kiljoy001-infernode/claude/cool-carson-qppvm0 | 464a7b434141 | Covered
kiljoy001-infernode/claude/dp9ik-9front | b7f84a3c0004 | Covered
kiljoy001-infernode/claude/eager-clarke-kpx9ms | ea87ebbbd5e5 | Separate tip
kiljoy001-infernode/claude/eloquent-franklin-0jdqj8 | c338ee4285de | Covered
kiljoy001-infernode/claude/epic-allen-8hluqw | 80c6e77365ad | Separate tip
kiljoy001-infernode/claude/fervent-wright-p79cuk | 3e055f6b8bf5 | Separate tip
kiljoy001-infernode/claude/focused-bohr-4kxfsj | 4b4905ad2291 | Separate tip
kiljoy001-infernode/claude/friendly-gauss-scsr2g | 1bfc44b3549c | Covered
kiljoy001-infernode/claude/gallant-heisenberg-1x4cro | 6e1cac23cfa9 | Separate tip
kiljoy001-infernode/claude/gifted-euler-1g55xi | fa6f4f1782ed | Covered
kiljoy001-infernode/claude/github-issues-triage-806w4b | 79e212b4905d | Separate tip
kiljoy001-infernode/claude/gracious-davinci-yc8rm6 | 2d7ce921dfea | Covered
kiljoy001-infernode/claude/gracious-shannon-ijldbn | ef1e03df491c | Covered
kiljoy001-infernode/claude/happy-hopper-kupe14 | 0a600acf178c | Separate tip
kiljoy001-infernode/claude/happy-maxwell-n3wbo6 | 62ce2a6ac541 | Covered
kiljoy001-infernode/claude/inferno-raspberry-pi-bare-metal-x5vdpo | 9615f3298bef | Separate tip
kiljoy001-infernode/claude/infernode-code-signing-733bms | 6f2a981f042a | Separate tip
kiljoy001-infernode/claude/infernode-jira-tickets-JPeHW | b5aec1156eb0 | Separate tip
kiljoy001-infernode/claude/infernode-multiplexed-video-CXlxj | 908dc2bbbf27 | Separate tip
kiljoy001-infernode/claude/infr-318-mistral-harness-fixes | 709b1b3db955 | Separate tip
kiljoy001-infernode/claude/intelligent-ramanujan-9i6xxy | 5dbc5ff30d70 | Separate tip
kiljoy001-infernode/claude/kind-dirac-dkv82s | 935a8dbb81c2 | Covered
kiljoy001-infernode/claude/linux-fido2-support | ae1eaabc4f8f | Separate tip
kiljoy001-infernode/claude/macos-gui-split | 0dc6b835109b | Covered
kiljoy001-infernode/claude/mail-calendar-integrations-status-h4ttV | 7165093f0252 | Separate tip
kiljoy001-infernode/claude/mobile-no-cli-backends | 4c85102ba71e | Covered
kiljoy001-infernode/claude/nice-gauss-ter1xw | 6683c106b394 | Separate tip
kiljoy001-infernode/claude/nice-newton-a9djth | d4be11b45c96 | Covered
kiljoy001-infernode/claude/nifty-brown-473cbx | dc382d73c2ac | Covered
kiljoy001-infernode/claude/openClaw-gap-analysis-NiyeY | dc4c0f6aff8e | Separate tip
kiljoy001-infernode/claude/osk-logon-pi | c53a057befe1 | Covered
kiljoy001-infernode/claude/osk-phone-labels | 2bf0c651de95 | Covered
kiljoy001-infernode/claude/pensive-cori-oi5h6d | 79ae4d0d60d9 | Separate tip
kiljoy001-infernode/claude/pensive-mccarthy-1ghjyf | aa950368c8bc | Covered
kiljoy001-infernode/claude/pi-3b-zero-2w-benchmarks-fvi8qt | 6fcb4f281b5c | Covered
kiljoy001-infernode/claude/pr-conflict-resolution-8C5wY | 90f4f1bc01a8 | Separate tip
kiljoy001-infernode/claude/practical-knuth-akzyzr | 78a2f46beefa | Separate tip
kiljoy001-infernode/claude/quirky-goodall-fjoskb | e60aa0c334eb | Separate tip
kiljoy001-infernode/claude/quirky-ptolemy-h5flyf | 4962e5bb47e6 | Separate tip
kiljoy001-infernode/claude/readme-register-zero2w | aafbd8b84de4 | Covered
kiljoy001-infernode/claude/reconsider-tk-infernode-3POCa | 7e094448e713 | Separate tip
kiljoy001-infernode/claude/scrub-hellaphone-signing-id | 48cb158fee1d | Separate tip
kiljoy001-infernode/claude/sdrfs-live-fixes | 5d3284901244 | Covered
kiljoy001-infernode/claude/search-todos-create-jira-rX1nn | 4855ce724c43 | Separate tip
kiljoy001-infernode/claude/secstore-cnsa-migrate | d51bd5c4b94e | Covered
kiljoy001-infernode/claude/serene-pasteur-cf1nwr | 35d98f5c2543 | Separate tip
kiljoy001-infernode/claude/sleepy-bardeen-bnbkua | 9a1a0cd58ed8 | Separate tip
kiljoy001-infernode/claude/spec-driven-development-v9w85u | 92d0e2bcdcc0 | Separate tip
kiljoy001-infernode/claude/stoic-franklin-djoe8d | 6db26393d6ba | Separate tip
kiljoy001-infernode/claude/upbeat-allen-uc5foi | 87069f9c0d32 | Separate tip
kiljoy001-infernode/claude/vibrant-noether-xh0i28 | 3f19d5167f91 | Separate tip
kiljoy001-infernode/claude/vibrant-wright-wqz4e6 | 97e1fa3b52b4 | Covered
kiljoy001-infernode/claude/wonderful-faraday-ju391o | 3124fbd93359 | Separate tip
kiljoy001-infernode/claude/wonderful-hawking-fperdx | 06a082b0f669 | Covered
kiljoy001-infernode/claude/xenith-agent-grind | f3cedaad6ca8 | Covered
kiljoy001-infernode/claude/youthful-cannon-yumhka | 09d5aefa6683 | Separate tip
kiljoy001-infernode/claude/zealous-knuth-0jmfrq | 5586f4c35da7 | Separate tip
kiljoy001-infernode/dependabot/github_actions/codeql-action-9bb51a497a | 9572c9ddd6a5 | Covered
kiljoy001-infernode/dependabot/github_actions/sigstore/cosign-installer-4.1.3 | 00378921c451 | Covered
kiljoy001-infernode/dependabot/pip/tools/claude-gate/aiohttp-3.14.5 | 9d261ee3e625 | Covered
kiljoy001-infernode/dependabot/pip/tools/claude-gate/claude-agent-sdk-0.2.179 | 9e3ea6d8fcb5 | Covered
kiljoy001-infernode/diag/heapaudit-1107 | 6149f40ed5bf | Separate tip
kiljoy001-infernode/diag/tcp-reset-1108 | 69b747a4d9f9 | Separate tip
kiljoy001-infernode/docs/camera-register-comments | 5149f1b6bb2c | Covered
kiljoy001-infernode/docs/camera-test-video | 57edc2d644ee | Covered
kiljoy001-infernode/docs/changelog-1132-1150 | 5095bbdf0fe6 | Covered
kiljoy001-infernode/docs/charon-multivm | fbdcb87a13ca | Covered
kiljoy001-infernode/docs/composition-space-time | 9eff99b5bd6e | Covered
kiljoy001-infernode/docs/device-letters-after-moves | d147d1b916d5 | Separate tip
kiljoy001-infernode/docs/imx708-provenance | a1c22d6efd84 | Separate tip
kiljoy001-infernode/docs/overview-refresh-nov-2026 | 99fd53e3f4f6 | Covered
kiljoy001-infernode/docs/readme-refresh | 59021932e97c | Separate tip
kiljoy001-infernode/docs/security-support-period | b0069d4a3df1 | Covered
kiljoy001-infernode/exp/loss-injection | b7e3ddcd0493 | Covered
kiljoy001-infernode/exp/sdg-video | bf143c6f49f1 | Separate tip
kiljoy001-infernode/feat/aa-geometry | e585846ec852 | Separate tip
kiljoy001-infernode/feat/audiostat | da415915b484 | Covered
kiljoy001-infernode/feat/bt-le-coc | e3bfb93c9821 | Separate tip
kiljoy001-infernode/feat/camera-usp | 89a77f2e9096 | Covered
kiljoy001-infernode/feat/camsrv-live-rotate | 9560058ccef4 | Covered
kiljoy001-infernode/feat/camsrv-ndvi | 90ff33dbedad | Covered
kiljoy001-infernode/feat/camsrv-shading | eea3f034f3bc | Covered
kiljoy001-infernode/feat/camsrv-wb | 86026cd49335 | Covered
kiljoy001-infernode/feat/cnsa-login | d36325a5749a | Covered
kiljoy001-infernode/feat/ctr-drbg | ae8600c4e24e | Covered
kiljoy001-infernode/feat/draw-warp | b4477964bd24 | Covered
kiljoy001-infernode/feat/hdmi-audio | d897892ff4f5 | Covered
kiljoy001-infernode/feat/i420tojpg | cfd3a64e6e89 | Covered
kiljoy001-infernode/feat/layers-class-colours | c12e87294b78 | Covered
kiljoy001-infernode/feat/matrix-env | 6f4633320996 | Separate tip
kiljoy001-infernode/feat/matrix-picker-menu | 6d8537eea9b9 | Separate tip
kiljoy001-infernode/feat/matrix-skill-grind | 6cee05fb3da1 | Separate tip
kiljoy001-infernode/feat/ns-topology | f67384ed034e | Covered
kiljoy001-infernode/feat/phase2b1-sdl3-activity | b296f54925fb | Separate tip
kiljoy001-infernode/feat/pi5-uart10-input | 3dd9b16f1675 | Separate tip
kiljoy001-infernode/feat/setup-greeting-file | 66e660df237c | Separate tip
kiljoy001-infernode/feat/soak-fs-video | 397c85de056a | Covered
kiljoy001-infernode/feat/ssl-gcm | 0d09e66a4f9d | Covered
kiljoy001-infernode/feat/styxbrick | b66d0f2944ca | Covered
kiljoy001-infernode/feat/styxbrick-sdg | 9f8dacc1b2ca | Separate tip
kiljoy001-infernode/feat/styxbrick-tls | 92586c27a271 | Separate tip
kiljoy001-infernode/feat/veltro-harness | b4c314d8ebdf | Covered
kiljoy001-infernode/feat/vid9p-replay | d7b7196d1df7 | Covered
kiljoy001-infernode/feat/video-jpeg | 549c22db060a | Covered
kiljoy001-infernode/feat/wm-camera-menu | b031c0b01fae | Separate tip
kiljoy001-infernode/fix/agent-harness-cnsamode | 36c8233f6a84 | Separate tip
kiljoy001-infernode/fix/agent-harness-grind-2 | d813aea808c4 | Covered
kiljoy001-infernode/fix/announced-socket-hangup | 829442928ba0 | Separate tip
kiljoy001-infernode/fix/arm64-clock-drift | 3517fc06eac7 | Covered
kiljoy001-infernode/fix/camera-live-edge | cb97a6365352 | Covered
kiljoy001-infernode/fix/charon-srcset-sizes | 2a88330a2fdf | Covered
kiljoy001-infernode/fix/chat-logging-and-hello-meltdown | 991e2f7ed70c | Separate tip
kiljoy001-infernode/fix/devprog-read-ownfds | f6cd7a8c593c | Covered
kiljoy001-infernode/fix/dossrv-cache | 0985aaa09fe7 | Covered
kiljoy001-infernode/fix/emu-pool-gb | 454e48277642 | Covered
kiljoy001-infernode/fix/ether-tx-carry-frame | ac4e68554ae5 | Covered
kiljoy001-infernode/fix/fversion-msize | 5a4d9a8eeceb | Covered
kiljoy001-infernode/fix/gpio-gen-name | 1baf2718a690 | Covered
kiljoy001-infernode/fix/hellaphone-phase0-bionic | b4c5fc3ca3f8 | Separate tip
kiljoy001-infernode/fix/idle-gc-orphans | 3171311c2c1d | Covered
kiljoy001-infernode/fix/infr-129-conv-nilguards-and-workspace | 7f2d5461f6bd | Separate tip
kiljoy001-infernode/fix/infr-421-linux-fault-trace | cb2948856aac | Separate tip
kiljoy001-infernode/fix/ipv6-reassembly-bounds | 413d98c23853 | Covered
kiljoy001-infernode/fix/js-shape-share | 8f96d2c5f6ff | Covered
kiljoy001-infernode/fix/libkern-word-copy | 30ae2c63bef9 | Covered
kiljoy001-infernode/fix/listen-a-concurrent | 18c1bf72dcb3 | Covered
kiljoy001-infernode/fix/listener-hardening | a6557edcee65 | Separate tip
kiljoy001-infernode/fix/llm-gate-hint | 7503d5e8a160 | Covered
kiljoy001-infernode/fix/llmsrv-context-window | 1c533d347099 | Separate tip
kiljoy001-infernode/fix/loopback-queue | 7a98cb0670bc | Covered
kiljoy001-infernode/fix/lucifer-app-ns | 14a402247702 | Separate tip
kiljoy001-infernode/fix/lucifer-zone-cursor | 216432219688 | Covered
kiljoy001-infernode/fix/macos-build-ndate-and-version-stamp | 2226e9dceec3 | Separate tip
kiljoy001-infernode/fix/macos-headless-preflight | 45cdec5fa8a2 | Separate tip
kiljoy001-infernode/fix/macos-suite-backstop-wikifs-trace | 6dfad8a987d6 | Covered
kiljoy001-infernode/fix/mbox-interrupts-on | c0f80d1178a4 | Covered
kiljoy001-infernode/fix/mermaid-flow-labels-edges | 22f4ea17392a | Covered
kiljoy001-infernode/fix/mount-cmd-hangup | b9e74d36fb13 | Separate tip
kiljoy001-infernode/fix/msg-response-flow | f1b4f7a8230b | Separate tip
kiljoy001-infernode/fix/native-gc-epochs | 1924df46cc1b | Covered
kiljoy001-infernode/fix/no-shared-keyring-key | a02079cca707 | Covered
kiljoy001-infernode/fix/one-boot | 1c0819f040c7 | Covered
kiljoy001-infernode/fix/pi3-bt-board-address | 5b663757e655 | Covered
kiljoy001-infernode/fix/pi5-camera-dirty-lines | 3d73329dc5d2 | Covered
kiljoy001-infernode/fix/prog-group-races | 735053c4dd84 | Separate tip
kiljoy001-infernode/fix/release-keychain-timeout | ea1b2180ef47 | Covered
kiljoy001-infernode/fix/release-macos15-headless | 21dfba593c15 | Covered
kiljoy001-infernode/fix/remap-strips | d29cf485e064 | Covered
kiljoy001-infernode/fix/rp1-tx-full | 164926ccf722 | Separate tip
kiljoy001-infernode/fix/sdg-lowordereph-macos | 24f5fc8afdc8 | Covered
kiljoy001-infernode/fix/sdg-window | f5a6f8751515 | Covered
kiljoy001-infernode/fix/sdr-readahead | 9d3d8ea6e7a5 | Covered
kiljoy001-infernode/fix/soak-hold-once | c4716b8510bb | Separate tip
kiljoy001-infernode/fix/soak-runs-quote | 852785a797f6 | Covered
kiljoy001-infernode/fix/ssl-killed-call | 63a8da115266 | Covered
kiljoy001-infernode/fix/strip-harmony-reasoning-leak | e9008f6534fe | Separate tip
kiljoy001-infernode/fix/task-comma-delimited-args | 681f42436bf2 | Separate tip
kiljoy001-infernode/fix/tcp-sack-loss | b93a1b88206d | Covered
kiljoy001-infernode/fix/tcp-usable-underflow | ff9d0af5379a | Covered
kiljoy001-infernode/fix/usb-port-setup-retry | 6f325293aa88 | Separate tip
kiljoy001-infernode/fix/veltro-audit-init-race | 0b2d575141e4 | Separate tip
kiljoy001-infernode/fix/veltro-tool-results | 94be25fa4b9f | Separate tip
kiljoy001-infernode/fix/visionfs-ctl-place | 70b10034b4dd | Covered
kiljoy001-infernode/fix/wifi-address-message | 9eea85bb7872 | Covered
kiljoy001-infernode/fix/wifi-rejoin-dhcp | eae3e286f6d5 | Covered
kiljoy001-infernode/fix/windows-libdraw-badrect | ae0f81369cbe | Covered
kiljoy001-infernode/fix/windows-release-dlls | 05e557e7439a | Separate tip
kiljoy001-infernode/fix/windows-tk | de9300946686 | Covered
kiljoy001-infernode/fix/windows-vcruntime | bdd177b6fc3e | Covered
kiljoy001-infernode/fix/windows-xenith | d9bd967cadb1 | Covered
kiljoy001-infernode/fix/xhci-killed-stop | 840ea24d0d26 | Covered
kiljoy001-infernode/osport-chan | 88c1bdf687e3 | Covered
kiljoy001-infernode/osport-clock | 9dc4648ee72c | Covered
kiljoy001-infernode/osport-cons | d949baafb7de | Covered
kiljoy001-infernode/osport-foundation | d8a716d06bdd | Covered
kiljoy001-infernode/osport-mount | c935a67b4494 | Covered
kiljoy001-infernode/osport-procs | e590c535774e | Covered
kiljoy001-infernode/osport-qio | 234a0a9412bf | Covered
kiljoy001-infernode/osport-ringdev | 3634eb95dd81 | Covered
kiljoy001-infernode/osport-tod | 0a5f5aed7f19 | Covered
kiljoy001-infernode/pdfinn-patch-1 | c2435fc64931 | Covered
kiljoy001-infernode/perf/9p-msize | f1c7d6c2b6cd | Covered
kiljoy001-infernode/perf/aes-arm64 | 4a4b49654b05 | Covered
kiljoy001-infernode/perf/feed-inflight | 7a5ca218ead0 | Covered
kiljoy001-infernode/perf/ghash-pmull | a701e49fc3ea | Covered
kiljoy001-infernode/perf/tcp-rtomin | 31ba5f90645c | Covered
kiljoy001-infernode/release/0.11.1 | f97ea0bdf7dd | Covered
kiljoy001-infernode/release/changelog-next | 06ab128b080f | Covered
kiljoy001-infernode/release/pi5-in-downloads | ec218a552349 | Covered
kiljoy001-infernode/security/0.9.0-patch | 032c16932478 | Separate tip
kiljoy001-infernode/security/gefs-hostile-media | 0cf9f395fd71 | Covered
kiljoy001-infernode/security/namespace-path-grants | 3af861e78f35 | Separate tip
kiljoy001-infernode/security/production-dis-fuzzer | 5af9cd8693fb | Separate tip
kiljoy001-infernode/soak/pi5-release | be6aa0e01789 | Separate tip
kiljoy001-infernode/store/rpi-imager-wording | 5889b8fd8f8c | Covered
kiljoy001-infernode/test/codex-oauth | aa715965e944 | Separate tip
kiljoy001-infernode/test/disconnect-fuzz | 4fa3fcc14cd7 | Covered
kiljoy001-infernode/test/msg-eval-bridge | 01e3f39ecbdb | Separate tip
kiljoy001-infernode/test/piimage-card-settings | ac4aa41701eb | Covered
### Wiki or placeholder

Separate wiki or README history without a system source tree. 3 heads and 3 outside commit IDs.

Ref | Original tip | Coverage
---|---|---
dufresnep-inferno-os/main | 1b1f765986c1 | Separate tip
npe9-inferno/wiki | 95acdcd29bc3 | Separate tip
szhilkin-inferno-openmoko/wiki | 360bbbaa11a3 | Separate tip
