# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build System

NFS-Ganesha uses CMake as its build system with out-of-tree builds preferred:

```bash
# Basic build process
mkdir build_dir && cd build_dir
cmake ../src
make
make install
```

Key CMake configurations:
- `CMAKE_BUILD_TYPE=Maintainer` - Strict compilation mode for development
- `BUILD_CONFIG=everything` - Enables all available features (see src/cmake/build_configurations/)
- `-D_USE_9P=OFF/ON` - Enable/disable 9P protocol support
- `-DALLOCATOR=tcmalloc` - Use tcmalloc allocator
- `-DUSE_SYSTEM_NTIRPC=ON` - Use system-installed libntirpc instead of submodule

The libntirpc library is included as a git submodule and must be initialized:
```bash
git submodule update --init
```

## Testing Commands

**Run Ganesha for testing:**
```bash
src/test/run_test_mode.sh <build_path>
```

**Key test suites:**
- Connectathon (cthon04) - Basic NFS functionality tests
- pynfs - NFS4.0 and NFS4.1 protocol compliance tests
- Google Test suite in `src/gtest/` for FSAL API and NFS4 latency testing

## Code Architecture

**Core Components:**
- **FSAL (File System Abstraction Layer)** - `src/FSAL/` - Provides unified interface to different storage backends
  - FSAL_VFS - POSIX filesystem backend
  - FSAL_GPFS - IBM GPFS support
  - FSAL_CEPH - Ceph filesystem integration
  - FSAL_GLUSTER - GlusterFS support
  - Stackable_FSALs/FSAL_MDCACHE - Metadata caching layer
- **Protocols** - `src/Protocols/` - NFS3/4, 9P, NLM, RQUOTA protocol implementations
- **MainNFSD** - `src/MainNFSD/` - Core NFS daemon with worker threads and RPC dispatching
- **SAL (State Abstraction Layer)** - `src/SAL/` - NFS state management (locks, opens, delegations)
- **RPCAL** - `src/RPCAL/` - RPC and connection management
- **Support** - `src/support/` - Common utilities, export management, client management

**Configuration System:**
- Uses custom configuration parsing in `src/config_parsing/`
- Main config typically in `/etc/ganesha/ganesha.conf`
- Sample configs in `src/config_samples/`

**Key Data Structures:**
- Export management for sharing filesystem paths
- Client manager for tracking NFS clients
- Handle-based file operations across FSALs
- AVL trees and hash tables for efficient lookups

## Development Workflow

**Code Contributions:**
- All patches submitted via Gerrithub for review (not GitHub PRs)
- Install git hooks: `src/scripts/git_hooks/install_git_hooks.sh`
- Use `git commit --signoff` for all commits
- Push to Gerrithub: `git push gerrit HEAD:refs/for/next`

**Development Branch:** `next` (main development branch)

**Code Quality Tools:**
- Checkpatch integration for style checking
- Coverity static analysis support
- Valgrind integration for memory debugging

## FSAL Development

Each FSAL provides standardized operations (lookup, read, write, create, etc.) through a common interface. New FSALs should implement the methods defined in `include/fsal_api.h`. The MDCACHE stackable FSAL provides caching and can be layered on top of any base FSAL.