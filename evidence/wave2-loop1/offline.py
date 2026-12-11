#!/usr/bin/env python3
"""Run a command with socket creation denied by an inherited seccomp filter."""
import ctypes
import errno
import os
import socket
import sys

lib = ctypes.CDLL('libseccomp.so.2', use_errno=True)
lib.seccomp_init.argtypes = [ctypes.c_uint32]
lib.seccomp_init.restype = ctypes.c_void_p
lib.seccomp_syscall_resolve_name.argtypes = [ctypes.c_char_p]
lib.seccomp_rule_add.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_int, ctypes.c_uint]
lib.seccomp_load.argtypes = [ctypes.c_void_p]
ctx = lib.seccomp_init(0x7fff0000)  # allow other syscalls
assert ctx
for name in (b'socket', b'socketpair'):
    nr = lib.seccomp_syscall_resolve_name(name)
    assert nr >= 0
    assert lib.seccomp_rule_add(ctx, 0x00050000 | errno.ENETUNREACH, nr, 0) == 0
assert lib.seccomp_load(ctx) == 0
try:
    socket.socket()
except OSError as exc:
    assert exc.errno == errno.ENETUNREACH
    print('Offline guard: socket creation denied (ENETUNREACH)', flush=True)
else:
    raise RuntimeError('offline guard failed')
os.execvp(sys.argv[1], sys.argv[1:])
