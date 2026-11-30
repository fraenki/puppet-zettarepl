# frozen_string_literal: true

require_relative '../../../puppet_x/zettarepl/provider_base'
require_relative '../../../puppet_x/zettarepl/private_key_file'

Puppet::Type.type(:zettarepl_transport).provide(:ruby) do
  desc 'Manages transports in the zettarepl definition file.'

  include PuppetX::Zettarepl::ProviderBase

  def self.section
    'transports'
  end

  # Adds the content of `private_key_file` as `private-key` to the config.
  #
  # @param value [Hash] the config of the resource
  # @return [Hash] the definition of the transport
  # @raise [Puppet::Error] if the private key file cannot be read
  def entry_config(value)
    PuppetX::Zettarepl::PrivateKeyFile.merge(value, resource[:private_key_file])
  end
end
