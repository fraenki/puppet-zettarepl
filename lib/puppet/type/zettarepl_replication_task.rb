# frozen_string_literal: true

require 'puppet/parameter/boolean'

Puppet::Type.newtype(:zettarepl_replication_task) do
  desc <<-DOC
    @summary Manages a replication task in the zettarepl definition file.

    The task is stored in the `replication-tasks` section of
    /usr/local/etc/zettarepl.yaml. The `config` hash is written as-is and
    replaces the whole task definition. Validation is performed by zettarepl,
    not by Puppet.

    @example Push snapshots to a remote host
      zettarepl_replication_task { 'data_offsite':
        ensure           => present,
        host_key_lookup  => true,
        private_key_file => '/root/.ssh/id_ed25519',
        config           => {
          'direction'               => 'push',
          'transport'               => {
            'type'     => 'ssh',
            'hostname' => 'backup.example.com',
            'username' => 'root',
          },
          'source-dataset'          => ['tank/data'],
          'target-dataset'          => 'backup/data',
          'recursive'               => true,
          'periodic-snapshot-tasks' => ['data_hourly'],
          'auto'                    => true,
          'retention-policy'        => 'source',
        },
      }
  DOC

  ensurable do
    desc 'Whether the replication task should be present or absent.'

    defaultvalues
    defaultto :present
  end

  newparam(:name, namevar: true) do
    desc 'The name of the replication task.'

    validate do |value|
      raise ArgumentError, 'name must be a non-empty string' unless value.is_a?(String) && !value.empty?
    end
  end

  newproperty(:config) do
    desc <<-DOC
      A hash with the complete task definition, using the keys of the
      zettarepl `replication-tasks` section (e.g. `direction`, `transport`,
      `source-dataset`, `target-dataset`, `retention-policy`). Treated as
      sensitive if the transport contains a private key.
    DOC

    # The definition contains a private key if the transport has one or it
    # is read from `private_key_file`.
    sensitive do
      transport = resource[:config].is_a?(Hash) ? resource[:config]['transport'] : nil
      !resource[:private_key_file].nil? || (transport.is_a?(Hash) && transport.key?('private-key'))
    end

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

  newparam(:host_key_lookup, boolean: true, parent: Puppet::Parameter::Boolean) do
    desc <<-DOC
      Whether Puppet looks up the SSH host keys of the remote host and writes
      them as `host-key` to the transport in `config`. The keys are taken from
      /etc/ssh/ssh_known_hosts. Without an entry there, the host key of the
      current definition is kept, or, if there is none, the keys are fetched
      with ssh-keyscan, using `connect-timeout` of the transport (default 10
      seconds) as timeout. Requires a transport hash with `hostname` and must
      not be combined with `host-key` in the transport.
    DOC

    defaultto :false
  end

  newparam(:private_key_file) do
    desc <<-DOC
      The absolute path of a private key file on the managed node. The file is
      read when the resource is applied and its content is written as
      `private-key` to the transport in `config`. Requires a transport hash
      and must not be combined with `private-key` in the transport.
    DOC

    validate do |value|
      raise ArgumentError, 'private_key_file must be an absolute path' unless Puppet::Util.absolute_path?(value)
    end
  end

  autorequire(:file) do
    self[:private_key_file]
  end

  validate do
    if self[:host_key_lookup] || self[:private_key_file]
      transport = self[:config].is_a?(Hash) ? self[:config]['transport'] : nil
      raise ArgumentError, 'host_key_lookup and private_key_file require a transport hash in config' if !transport.nil? && !transport.is_a?(Hash)

      if self[:host_key_lookup] && transport.is_a?(Hash) && transport.key?('host-key')
        raise ArgumentError, 'host_key_lookup must not be combined with host-key in the transport'
      end
      if self[:private_key_file] && transport.is_a?(Hash) && transport.key?('private-key')
        raise ArgumentError, 'private_key_file must not be combined with private-key in the transport'
      end
    end
  end
end
