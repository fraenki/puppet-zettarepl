# Changelog
All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](http://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](http://semver.org/spec/v2.0.0.html).

## [2.0.1] - 2026-12-01

### Fixed
* Hide private keys in changes of replication tasks and settings

## [2.0.0] - 2026-12-01

### Changed
* Move parameters `$host_key_lookup` and `$private_key_file` to replication tasks

### Removed
* Remove type `zettarepl_transport` and parameter `$transports`

## [1.1.0] - 2026-11-30

### Added
* Add new parameter `$private_key_file`
* Add new parameter `$host_key_lookup`

## [1.0.1] - 2026-11-17

### Fixed
* Fix require relative paths

## 1.0.0 - 2026-11-17
Initial release.

[Unreleased]: https://github.com/fraenki/puppet-zettarepl/compare/v2.0.1...HEAD
[2.0.1]: https://github.com/fraenki/puppet-zettarepl/compare/v2.0.0...v2.0.1
[2.0.0]: https://github.com/fraenki/puppet-zettarepl/compare/v1.1.0...v2.0.0
[1.1.0]: https://github.com/fraenki/puppet-zettarepl/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/fraenki/puppet-zettarepl/compare/v1.0.0...v1.0.1
[#1]: https://github.com/fraenki/puppet-zettarepl/pull/1
