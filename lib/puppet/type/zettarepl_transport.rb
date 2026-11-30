# frozen_string_literal: true

require 'puppet/parameter/boolean'

Puppet::Type.newtype(:zettarepl_transport) do
  desc <<-DOC
    @summary Manages a named transport in the zettarepl definition file.

    The transport is stored in the `transports` section of
    /usr/local/etc/zettarepl.yaml and can be referenced by name in the
    `transport` key of replication tasks. The `config` hash is written as-is
    and replaces the whole transport definition. Validation is performed by
    zettarepl, not by Puppet.

    The `config` property is always treated as sensitive, because SSH
    transports contain a private key.

    The private key is either passed in `config` as `private-key` or read
    from a file on the managed node (`private_key_file`). The host key is
    either passed in `config` as `host-key` or looked up by Puppet
    (`host_key_lookup`).

    @example Define an SSH transport
      zettarepl_transport { 'backup_host':
        ensure => present,
        config => {
          'type'        => 'ssh',
          'hostname'    => 'backup.example.com',
          'username'    => 'root',
          'private-key' => $private_key,
          'host-key'    => 'ssh-ed25519 AAAA...',
        },
      }

    @example Define an SSH transport with a private key file
      zettarepl_transport { 'backup_host':
        ensure           => present,
        private_key_file => '/root/.ssh/id_ed25519',
        config           => {
          'type'     => 'ssh',
          'hostname' => 'backup.example.com',
          'username' => 'root',
          'host-key' => 'ssh-ed25519 AAAA...',
        },
      }

    @example Define an SSH transport with a looked up host key
      zettarepl_transport { 'backup_host':
        ensure          => present,
        host_key_lookup => true,
        config          => {
          'type'        => 'ssh',
          'hostname'    => 'backup.example.com',
          'username'    => 'root',
          'private-key' => $private_key,
        },
      }
  DOC

  ensurable do
    desc 'Whether the transport should be present or absent.'

    defaultvalues
    defaultto :present
  end

  newparam(:name, namevar: true) do
    desc 'The name of the transport.'

    validate do |value|
      raise ArgumentError, 'name must be a non-empty string' unless value.is_a?(String) && !value.empty?
    end
  end

  newproperty(:config) do
    desc <<-DOC
      A hash with the complete transport definition, using the keys of the
      zettarepl `transports` section (e.g. `type`, `hostname`, `username`,
      `private-key`, `host-key`).
    DOC

    sensitive true

    validate do |value|
      raise ArgumentError, 'config must be a Hash' unless value.is_a?(Hash)
    end

    # Compares the current definition with the definition the provider
    # writes for the config (including `private_key_file` and
    # `host_key_lookup`).
    define_method(:insync?) do |is|
      is == provider.entry_config(should)
    end
  end

  newparam(:private_key_file) do
    desc <<-DOC
      The absolute path of a private key file on the managed node. The file is
      read when the resource is applied and its content is written to the
      definition file as `private-key`. Must not be combined with
      `private-key` in `config`.
    DOC

    validate do |value|
      raise ArgumentError, 'private_key_file must be an absolute path' unless Puppet::Util.absolute_path?(value)
    end
  end

  newparam(:host_key_lookup, boolean: true, parent: Puppet::Parameter::Boolean) do
    desc <<-DOC
      Whether Puppet looks up the SSH host keys of `hostname` (and `port`) in
      `config` and writes them to the definition file as `host-key`. The keys
      are taken from /etc/ssh/ssh_known_hosts. Without an entry there, the
      host key of the current definition is kept, or, if there is none, the
      keys are fetched with ssh-keyscan, using `connect-timeout` from
      `config` (default 10 seconds) as timeout. Must not be combined with
      `host-key` in `config`.
    DOC

    defaultto :false
  end

  autorequire(:file) do
    self[:private_key_file]
  end

  validate do
    if self[:private_key_file] && self[:config].is_a?(Hash) && self[:config].key?('private-key')
      raise ArgumentError, 'private_key_file must not be combined with private-key in config'
    end
    if self[:host_key_lookup] && self[:config].is_a?(Hash) && self[:config].key?('host-key')
      raise ArgumentError, 'host_key_lookup must not be combined with host-key in config'
    end
  end
end
