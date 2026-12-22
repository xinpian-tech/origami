# Origami

Reusable [Nixbot](https://github.com/Mic92/nixbot) actions for Nix flakes.
Publish store paths, manage release pins in a [niks3](https://github.com/Mic92/niks3)
cache, or send build results to Telegram.

| Action | Effect constructor | Command |
| --- | --- | --- |
| [Upload store paths](actions/publish-cache) | `lib.mkPublishCacheEffect` | `publish-cache` |
| [Publish named closures](actions/publish-closures) | `lib.mkPublishClosuresEffect` | `publish-closures` |
| [Report build results](actions/notify-telegram) | `lib.mkTelegramEffect` | `notify-telegram` |

The commands run on an `x86_64-linux` controller. Origami pins its own
nixpkgs and Nixbot so the project being built can use a different toolchain.

## Publish a release

Add Origami to your flake. This example builds a package and publishes it as
`hello-stable` on successful pushes to `main`. Set the branch and cache URL
to match your project.

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    origami.url = "github:xinpian-tech/origami";
  };

  outputs = { self, nixpkgs, origami, ... }: {
    packages.x86_64-linux.default = nixpkgs.legacyPackages.x86_64-linux.hello;

    herculesCI = { primaryRepo, ... }: let
      inherit (nixpkgs.lib) optionalAttrs;
      inherit (origami.lib) mkPublishClosuresEffect;
    in {
      onPush.default.outputs.effects = optionalAttrs ((primaryRepo.branch or null) == "main") {
        publish = mkPublishClosuresEffect {
          cache = "https://cache.example.org";
          closures.hello-stable = self.packages.x86_64-linux.default;
        };
      };
    };
  };
}
```

Commit `flake.lock`. Use `nix flake update origami` to upgrade. Leave
`origami.inputs.nixpkgs.follows` unset to keep the controller tools pinned.

### Cache access

Enable workload identity on the controller. Configure niks3 to accept tokens
from that issuer for your audience, repository, branch, push event and effect
name (`default.publish` above). Grant write access and reserve the release
pin names, including their `-previous` counterparts, for the publishing
project. Keep publication restricted to trusted branches.

Both cache actions take an HTTPS `cache` URL. The optional `audience`
defaults to that URL. The effect declares the audience to Nixbot and niks3
uses `nixbot-id-token` to request short-lived credentials during upload.
No static cache token belongs in the flake.

### Release behavior

`closures` maps pin names to derivations or store paths. Origami uploads
all roots with `--verify-s3-integrity` before updating any pins. When
`hello-stable` changes, its previous target is saved as
`hello-stable-previous`. The first release only creates the current pin.

- Set `keepPrevious = false;` to leave rollback pins untouched.
- Use the same `lock` for all effects in a project that write the same pins.
  The default is `"publish-closures"`. Nixbot locks are scoped to a project.
- Pin updates are sequential. If an update fails, retry the same release
  before publishing another. The action skips unchanged pins, preserving
  their rollback targets.

For uploads without pins, replace the publish declaration with

```nix
publish = origami.lib.mkPublishCacheEffect {
  cache = "https://cache.example.org";
  paths = [ self.packages.x86_64-linux.default ];
};
```

Both constructors support Nixbot's `after` and `lock` options.
`mkPublishEffect` is an alias for `mkPublishCacheEffect`.

## Report build results

Add a build event handler alongside `onPush` in `herculesCI`.

```nix
onEvent.build_finished.telegram = origami.lib.mkTelegramEffect {
  extraText = "Release candidate builds";
  when.branches = [ "main" ];
};
```

Messages include the project, result, revision, build link and failed
attributes. They report the build result. Check publication separately.
For failures only, use `when.status = [ "failed" ];`. For pull requests,
the branch filter applies to the base branch. Treat `extraText` as public.

Configure a Nixbot per-repository secret file on the controller, outside
the Nix store, readable only by the administrator. For example, a NixOS
configuration for a Forgejo project might use

```nix
services.nixbot.effects.perRepoSecretFiles."gitea:example/widget" =
  "/var/lib/secrets/nixbot/widget.json";
```

Use a bot that can post to the target chat. The secret file has this shape.

```json
{
  "telegram": {
    "condition": "isDefaultBranch",
    "data": {
      "botToken": "<bot token>",
      "chatId": -1001234567890,
      "messageThreadId": 42
    }
  }
}
```

Omit `messageThreadId` for a chat without topics. Set `secret` on the effect
to change the lookup key. Effects with the same repository and branch
permissions can also request this secret.

## Compose custom effects

Use `origami.lib.mkEffect` and the executables from
`origami.packages.x86_64-linux` when you need custom ordering or deployment
logic. Both cache commands require `ORIGAMI_CACHE` and accept an optional
`ORIGAMI_AUDIENCE`. Declare that audience in `idTokenAudiences` on the effect.

```sh
publish-cache STORE_PATH...
publish-closures [--no-previous] JSON_OBJECT
notify-telegram [EXTRA_TEXT]
```

The JSON object maps pin names to store paths. The Telegram command runs
inside a `build_finished` event with the `telegram` secret mapped.

## Development

```sh
nix flake check
```

Each directory under `actions/` contains a package and an effect.
Register them in `actions/default.nix` and `lib/default.nix`.

## License

[AGPL-3.0-only](LICENSE).
