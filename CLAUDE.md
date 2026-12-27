# Pecking Order

A World of Warcraft: Forever addon that lets players choose which windows sit in front of which (`/order`). The addon is the `PeckingOrder/` folder; what each file does is in [README.md](README.md#code). `icon/` holds the store logo and the script that draws `Icon.tga`.

## Releasing on CurseForge

After the one-time setup below, CurseForge builds and publishes the zip itself when a tag is pushed, using `.pkgmeta`. A pushed tag goes out to players, so **only push one when Harm asks for a release**.

1. Raise `## Version` in `PeckingOrder/PeckingOrder.toc` and add the same version to `PeckingOrder/CHANGELOG.md`. Merge to `main`.
2. Tag that commit on `main` and push the tag: `git tag 1.1.3 && git push origin 1.1.3`.
3. The tag name sets the release type: `alpha` in the name is Alpha, `beta` is Beta, anything else is a full Release. For a beta, tag `1.1.3-beta`.
4. Check the new file on CurseForge: release type, game version and changelog. The game version should follow `## Interface`.

- **New files in the repo ship to players** unless they are in the `ignore` list of `.pkgmeta`. Add anything that isn't part of the addon there. Files starting with a dot are always left out.
- Don't also upload the same version by hand: that makes a duplicate file.
- One-time setup, done by Harm: in the project's Source settings on authors.curseforge.com, choose this Git repository and package tags only. Then add a GitHub webhook with payload URL `https://www.curseforge.com/api/projects/<project ID>/package?token=<API token>` and the other settings left at their defaults. The token is a secret: never put it in the repo. [CurseForge's guide](https://support.curseforge.com/support/solutions/articles/9000197281-automatic-packaging).
