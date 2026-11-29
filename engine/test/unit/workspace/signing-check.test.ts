/**
 * Before a card starts, Forge checks the chosen key really signs (plan section 6),
 * and a card never starts if its commits would go out unsigned without that being chosen.
 */
import { execFileSync, spawnSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { signingDay, verifyWorkspaceSigning } from "../../../src/workspace/git-identity.js";

const who = { FORGE_GIT_AUTHOR_NAME: "Test Agent", FORGE_GIT_AUTHOR_EMAIL: "agent@example.test" };

describe("the signing check before a card starts", () => {
  it("does nothing when no identity is set", () => {
    expect(() => verifyWorkspaceSigning({})).not.toThrow();
  });

  it("refuses unsigned commits nobody chose", () => {
    expect(() => verifyWorkspaceSigning({ ...who })).toThrow(/unsigned wasn't chosen/);
  });

  it("allows unsigned commits when they were chosen", () => {
    expect(() => verifyWorkspaceSigning({ ...who, FORGE_GIT_UNSIGNED_OK: "1" })).not.toThrow();
  });

  it("refuses a key that can't sign", () => {
    const env = {
      ...process.env,
      ...who,
      FORGE_GIT_SIGNING_KEY: "NO-SUCH-KEY-1",
      GNUPGHOME: tmpdir(),
    };
    expect(() => verifyWorkspaceSigning(env)).toThrow(/didn't sign a test commit/);
  });
});

const hasSsh =
  spawnSync("ssh-agent", ["-h"]).error === undefined &&
  spawnSync("ssh-keygen", ["-?"]).error === undefined;

describe.skipIf(!hasSsh)("an SSH key held only by an agent signs", () => {
  let dir: string;
  let agent: { sock: string; pid: string };

  beforeAll(() => {
    dir = mkdtempSync(join(tmpdir(), "forge-ssh-sign-"));
    const sock = join(dir, "agent.sock");
    const out = execFileSync("ssh-agent", ["-s", "-a", sock]).toString();
    agent = { sock, pid: out.match(/SSH_AGENT_PID=(\d+)/)?.[1] ?? "" };
    const key = join(dir, "k");
    execFileSync("ssh-keygen", ["-q", "-t", "ed25519", "-N", "", "-C", "forge-test", "-f", key]);
    execFileSync("ssh-add", ["-q", key], { env: { ...process.env, SSH_AUTH_SOCK: sock } });
    rmSync(key); // only the agent holds the private half now
  });

  afterAll(() => {
    if (agent.pid) process.kill(Number(agent.pid));
    rmSync(dir, { recursive: true, force: true });
  });

  it("signs a test commit through the agent with only the public half on disk", () => {
    const env = {
      ...process.env,
      ...who,
      SSH_AUTH_SOCK: agent.sock,
      FORGE_GIT_SIGNING_FORMAT: "ssh",
      FORGE_GIT_SIGNING_KEY: join(dir, "k.pub"),
    };
    expect(() => verifyWorkspaceSigning(env)).not.toThrow();
  });

  it("signs whatever the person's global git config signs with, and whatever hooks it runs", () => {
    // The person's own config: 1Password's op-ssh-sign (it can't sign with Forge's key) and a hook that refuses.
    const program = join(dir, "op-ssh-sign");
    writeFileSync(program, "#!/bin/sh\necho 'error: 1Password: no matching key' >&2\nexit 1\n", {
      mode: 0o755,
    });
    const hooks = join(dir, "hooks");
    mkdirSync(hooks, { recursive: true });
    writeFileSync(join(hooks, "pre-commit"), "#!/bin/sh\nexit 1\n", { mode: 0o755 });
    writeFileSync(join(hooks, "commit-msg"), "#!/bin/sh\nexit 1\n", { mode: 0o755 });
    const global = join(dir, "person.gitconfig");
    // Its own copy of the public half, so an earlier pass (kept ten minutes) doesn't answer for this one.
    const pub = join(dir, "k-global.pub");
    copyFileSync(join(dir, "k.pub"), pub);
    writeFileSync(global, `[gpg "ssh"]\n\tprogram = ${program}\n[core]\n\thooksPath = ${hooks}\n`);
    const env = {
      ...process.env,
      ...who,
      GIT_CONFIG_GLOBAL: global,
      SSH_AUTH_SOCK: agent.sock,
      FORGE_GIT_SIGNING_FORMAT: "ssh",
      FORGE_GIT_SIGNING_KEY: pub,
    };
    expect(() => verifyWorkspaceSigning(env)).not.toThrow();
  });

  it("refuses when the agent no longer holds the key", () => {
    const env = {
      ...process.env,
      ...who,
      SSH_AUTH_SOCK: join(dir, "no-agent.sock"),
      FORGE_GIT_SIGNING_FORMAT: "ssh",
      FORGE_GIT_SIGNING_KEY: join(dir, "k.pub"),
    };
    expect(() => verifyWorkspaceSigning(env)).toThrow(/didn't sign/);
  });
});

const hasGpg = spawnSync("gpg", ["--version"]).error === undefined;

describe.skipIf(!hasGpg)("a GPG key that expired", () => {
  // gpg's agent listens inside GNUPGHOME, and a socket path is limited to 104 bytes: /tmp, not the long tmpdir().
  let home: string;
  const gpg = (args: string[]) =>
    execFileSync("gpg", ["--batch", "--pinentry-mode", "loopback", "--passphrase", "", ...args], {
      env: { ...process.env, GNUPGHOME: home },
      stdio: "pipe",
    }).toString();
  const keyOf = (email: string) => {
    const f = gpg(["--list-secret-keys", "--with-colons", email])
      .split("\n")
      .map((l) => l.split(":"));
    return {
      id: f.find((x) => x[0] === "sec")?.[4] ?? "",
      fpr: f.find((x) => x[0] === "fpr")?.[9] ?? "",
    };
  };

  beforeAll(() => {
    home = mkdtempSync("/tmp/forge-gpg-");
    gpg(["--quick-gen-key", "Valid Tester <valid@example.test>", "ed25519", "sign", "1y"]);
    gpg([
      "--quick-gen-key",
      "Expired Tester <expired@example.test>",
      "ed25519",
      "sign",
      "seconds=2",
    ]);
    execFileSync("sleep", ["3"]);
  }, 30_000);

  afterAll(() => {
    spawnSync("gpgconf", ["--kill", "gpg-agent"], { env: { ...process.env, GNUPGHOME: home } });
    rmSync(home, { recursive: true, force: true });
  });

  it("stops the card with the day it expired and gpg's renew command, not gpg's words", () => {
    const { id, fpr } = keyOf("expired@example.test");
    const env = { ...process.env, ...who, FORGE_GIT_SIGNING_KEY: id, GNUPGHOME: home };
    let message = "";
    try {
      verifyWorkspaceSigning(env);
    } catch (err) {
      message = (err as Error).message;
    }
    const day = signingDay(new Date());
    expect(message).toContain(`Your GPG key expired on ${day}.`);
    expect(message).toContain(`gpg --quick-set-expire ${fpr} 1y`);
    expect(message).toContain("let Forge make a key");
    expect(message).not.toContain("Unusable secret key");
  });

  it("still signs with a key that hasn't expired", () => {
    const env = {
      ...process.env,
      ...who,
      FORGE_GIT_SIGNING_KEY: keyOf("valid@example.test").id,
      GNUPGHOME: home,
    };
    expect(() => verifyWorkspaceSigning(env)).not.toThrow();
  });
});
