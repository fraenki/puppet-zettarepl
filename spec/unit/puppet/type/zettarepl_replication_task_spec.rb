# frozen_string_literal: true

require 'spec_helper'

describe Puppet::Type.type(:zettarepl_replication_task) do
  let(:resource) { described_class.new(name: 'example', config: { 'key' => 'value' }) }

  it 'uses name as the only namevar' do
    expect(described_class.key_attributes).to eq([:name])
  end

  it 'defaults ensure to present' do
    expect(resource[:ensure]).to eq(:present)
  end

  it 'accepts a config hash' do
    expect(resource[:config]).to eq('key' => 'value')
  end

  it 'rejects a config that is not a hash' do
    expect {
      described_class.new(name: 'example', config: 'value')
    }.to raise_error(Puppet::ResourceError, %r{config must be a Hash})
  end

  it 'rejects an empty name' do
    expect {
      described_class.new(name: '')
    }.to raise_error(Puppet::ResourceError, %r{name must be a non-empty string})
  end

  describe 'with a transport' do
    let(:transport) { { 'type' => 'ssh', 'hostname' => 'backup.example.com' } }
    let(:config) { { 'direction' => 'push', 'transport' => transport } }

    it 'defaults host_key_lookup to false' do
      expect(resource[:host_key_lookup]).to be false
    end

    it 'accepts an absolute private_key_file' do
      task = described_class.new(name: 'example', config: config, private_key_file: '/root/.ssh/id_ed25519')
      expect(task[:private_key_file]).to eq('/root/.ssh/id_ed25519')
    end

    it 'rejects a relative private_key_file' do
      expect {
        described_class.new(name: 'example', config: config, private_key_file: 'id_ed25519')
      }.to raise_error(Puppet::ResourceError, %r{private_key_file must be an absolute path})
    end

    it 'rejects private_key_file combined with private-key in the transport' do
      expect {
        described_class.new(name: 'example', config: { 'transport' => transport.merge('private-key' => 'key') }, private_key_file: '/root/.ssh/id_ed25519')
      }.to raise_error(Puppet::ResourceError, %r{private_key_file must not be combined})
    end

    it 'rejects host_key_lookup combined with host-key in the transport' do
      expect {
        described_class.new(name: 'example', config: { 'transport' => transport.merge('host-key' => 'ssh-ed25519 AAAA') }, host_key_lookup: true)
      }.to raise_error(Puppet::ResourceError, %r{host_key_lookup must not be combined})
    end

    it 'rejects host_key_lookup with a transport name' do
      expect {
        described_class.new(name: 'example', config: { 'transport' => 'backup' }, host_key_lookup: true)
      }.to raise_error(Puppet::ResourceError, %r{require a transport hash})
    end

    it 'autorequires the private key file' do
      catalog = Puppet::Resource::Catalog.new
      key_file = Puppet::Type.type(:file).new(name: '/root/.ssh/id_ed25519', ensure: 'file')
      task = described_class.new(name: 'example', config: config, private_key_file: '/root/.ssh/id_ed25519')
      catalog.add_resource(key_file, task)
      expect(task.autorequire.map { |rel| rel.source.ref }).to eq(['File[/root/.ssh/id_ed25519]'])
    end

    it 'treats config as sensitive with private_key_file' do
      task = described_class.new(name: 'example', config: config, private_key_file: '/root/.ssh/id_ed25519')
      expect(task.property(:config).sensitive).to be true
    end

    it 'treats config as sensitive with private-key in the transport' do
      task = described_class.new(name: 'example', config: { 'transport' => transport.merge('private-key' => 'key') })
      expect(task.property(:config).sensitive).to be true
    end

    it 'does not treat config as sensitive without a private key' do
      task = described_class.new(name: 'example', config: config)
      expect(task.property(:config).sensitive).to be false
    end

    it 'compares the config including the definition written by the provider' do
      task = described_class.new(name: 'example', config: config, host_key_lookup: true)
      allow(PuppetX::Zettarepl::HostKey).to receive(:merge).and_return(transport.merge('host-key' => 'ssh-ed25519 AAAA'))
      expect(task.property(:config).insync?(config.merge('transport' => transport.merge('host-key' => 'ssh-ed25519 AAAA')))).to be true
    end
  end
end
