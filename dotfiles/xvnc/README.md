## TigerVNC Server

XFCE is preferred; GNOME X11 and the system X session are used as fallbacks.
`config` explicitly sets `localhost=no` so the server listens on the Linac
network across both TigerVNC 1.8 (CentOS 7) and TigerVNC 1.11+ (AlmaLinux 9 /
Ubuntu).

> Note: RHEL 10 / AlmaLinux 10 removed Xorg Server and `tigervnc-server` from
> official repositories in favor of Wayland and `gnome-remote-desktop` (RDP).
> This `xvnc` configuration targets CentOS 7, AlmaLinux 9, and Ubuntu hosts
> running `tigervnc-standalone-server`.

### Usage (CentOS 7 / Ubuntu `vncserver`)

```shell
vncpasswd
vncserver :19
vncserver -list
vncserver -kill :19
```

### Usage (AlmaLinux 9 systemd `vncsession`)

On EL 9, `tigervnc-server` defaults to systemd `vncsession`
(`vncserver@:19.service`) instead of executing `~/.vnc/xstartup`:

- Map your display in `/etc/tigervnc/vncserver.users` (e.g. `:19=username`).
- Select the desktop via `session=xfce` in `~/.vnc/config` if the host does not
  need to share `~/.vnc/config` with legacy CentOS 7 `vncserver`.

### Tips

- **SSH tunnel** (display `:19` uses port `5919`):
  ```shell
  ssh -L 5919:localhost:5919 user@host
  ```
- **Resize dynamically** from inside the VNC session:
  ```shell
  xrandr --output VNC-0 --mode 1920x1080
  ```
- **Shared sessions**: uncomment `alwaysshared` in `~/.vnc/config` to allow
  multiple VNC clients to connect simultaneously without disconnecting each
  other.
