# frozen_string_literal: true

require_relative '../../../puppet_x/zettarepl/provider_base'
require_relative '../../../puppet_x/zettarepl/host_key'
require_relative '../../../puppet_x/zettarepl/private_key_file'

Puppet::Type.type(:zettarepl_replication_task).provide(:ruby) do
  desc 'Manages replication tasks in the zettarepl definition file.'

  include PuppetX::Zettarepl::ProviderBase

  def self.section
    'replication-tasks'
  end

  # Adds the content of `private_key_file` as `private-key` and, with
  # `host_key_lookup`, the host keys of the remote host as `host-key` to the
  # transport in the config.
  #
  # @param value [Hash] the config of the resource
  # @return [Hash] the definition of the replication task
  # @raise [Puppet::Error] if the config has no transport hash, the private
  #   key file cannot be read or no host key is found
  def entry_config(value)
    return value unless resource[:host_key_lookup] || resource[:private_key_file]

    transport = value['transport']
    raise Puppet::Error, "#{resource.ref}: host_key_lookup and private_key_file require a transport hash in config" unless transport.is_a?(Hash)

    transport = PuppetX::Zettarepl::PrivateKeyFile.merge(transport, resource[:private_key_file])
    transport = PuppetX::Zettarepl::HostKey.merge(transport, current_transport) if resource[:host_key_lookup]
    value.merge('transport' => transport)
  end

  private

  # @return [Hash, nil] the transport of the task in the definition file
  def current_transport
    current = @property_hash[:config]
    transport = current.is_a?(Hash) ? current['transport'] : nil
    transport.is_a?(Hash) ? transport : nil
  end
end
