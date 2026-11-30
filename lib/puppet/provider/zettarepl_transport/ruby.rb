# frozen_string_literal: true

require_relative '../../../puppet_x/zettarepl/provider_base'
require_relative '../../../puppet_x/zettarepl/host_key'
require_relative '../../../puppet_x/zettarepl/private_key_file'

Puppet::Type.type(:zettarepl_transport).provide(:ruby) do
  desc 'Manages transports in the zettarepl definition file.'

  include PuppetX::Zettarepl::ProviderBase

  def self.section
    'transports'
  end

  # Adds the content of `private_key_file` as `private-key` and, with
  # `host_key_lookup`, the host keys of the remote host as `host-key` to the
  # config.
  #
  # @param value [Hash] the config of the resource
  # @return [Hash] the definition of the transport
  # @raise [Puppet::Error] if the private key file cannot be read or no host
  #   key is found
  def entry_config(value)
    definition = PuppetX::Zettarepl::PrivateKeyFile.merge(value, resource[:private_key_file])
    definition = PuppetX::Zettarepl::HostKey.merge(definition, @property_hash[:config]) if resource[:host_key_lookup]
    definition
  end
end
