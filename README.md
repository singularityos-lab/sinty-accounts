# sinty-accounts

A native replacement for `accounts-daemon` (accountsservice) on SintyOS. It owns
`org.freedesktop.Accounts` on the system bus and serves the same object tree, so
the Singularity settings, the greeter, the lock screen, the portals and any
other client of the Accounts API keep working against it unchanged.

## Why it exists

SintyOS does not boot with systemd. accountsservice is the last desktop service
that still pulls `libsystemd` into the image: it links it to follow logins and
seats, so the image had to carry `libsystemd-shim` only to satisfy it.
Everything the desktop actually asks of it is a thin layer over the user
database, which a small static daemon can serve directly.

`sinty-accounts`:

- reads `/etc/passwd`, `/etc/shadow` and `/etc/group` itself, and notices when
  something else edits them;
- changes accounts through the shadow tools (`useradd`, `usermod`, `userdel`,
  `gpasswd`, `chage`), so the files stay consistent with every other tool;
- keeps per-user settings in `/var/lib/AccountsService/users/<name>` and icons
  in `/var/lib/AccountsService/icons/<name>`, the same places accountsservice
  uses, so an existing system keeps its data;
- authorizes through polkit with the same action ids as accountsservice when
  polkit is running, and falls back to membership of `wheel` (or `sudo`,
  `admin`) when it is not;
- serves the parental controls interfaces (`com.endlessm.ParentalControls.*`)
  out of the box, plus any extension interface described in
  `/usr/share/accountsservice/interfaces/`.

An icon is copied only when it is a regular file, not a symbolic link, an image,
at most 1 MB, and owned by the caller (administrators may use any file). The
daemon runs as root, so this keeps it from copying files the caller could not
read.

## What it serves

`/org/freedesktop/Accounts` implements `org.freedesktop.Accounts`:
`ListCachedUsers`, `FindUserById`, `FindUserByName`, `CreateUser`, `DeleteUser`,
`CacheUser`, `UncacheUser`, `GetUsersLanguages`, the `UserAdded` and
`UserDeleted` signals, and the `DaemonVersion`, `HasNoUsers`,
`HasMultipleUsers` and `AutomaticLoginUsers` properties.

Each person is `/org/freedesktop/Accounts/User<uid>` with
`org.freedesktop.Accounts.User`: every property and setter accountsservice
offers, `GetPasswordExpirationPolicy` and the `Changed` signal. `SetPassword`
takes a crypt(3) hash, as with accountsservice.

Login history (`LoginFrequency`, `LoginTime`, `LoginHistory`) is reported as
empty: SintyOS keeps no wtmp.

## Usage

    sinty-accountsd                       serve on the system bus
    sinty-accountsd -root DIR             use DIR/etc and DIR/var/lib instead of /
    sinty-accountsd -interfaces DIR       read extension interfaces from DIR
    sinty-accountsd -session-bus          serve on the session bus, for testing

## Use as a library

The service is the `sinty.accounts` package in `core`, published in the
Foundation registry. SintyOS serves it inside sinty-logind, which owns the
logins and the seat, so one process answers for users and sessions. The
package does no waiting of its own: the program that holds the bus connection
runs the loop and hands it what arrives.

    var service = accounts.NewService("/", interfaces)
    service.Start(&bus)
    // take accounts.BusName() on the bus
    service.Follow(&bus)
    // in the loop:
    //   a method call            -> service.Handle(&bus, call)
    //   a method return or error -> service.Returned(&bus, reply)
    //   service.Descriptor() readable -> service.Readable(&bus)
    //   after service.Deadline() ms   -> service.Due(&bus)

Polkit is asked without blocking: a call that needs an answer from polkit is
held until `Returned` receives it, then answered.

`sinty-accountsd` serves it on its own.

## Build

    make build            # build/sinty-accountsd
    make test             # compares the user database and the store with their references
    make check            # formatting and lint

Written in [Foundation](https://lang.foundation). Requires the Foundation SDK
1.0.0, Foundation Build and Linux. The packages it uses come from the
Foundation registry.

`core/testdata` holds the account files, the stand-ins for the shadow tools
and the references the tests are compared with, taken from the Go
implementation this one replaces.
