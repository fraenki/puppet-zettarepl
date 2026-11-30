# frozen_string_literal: true

require 'spec_helper'

describe Puppet::Type.type(:zettarepl_transport) do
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

  it 'marks config as sensitive' do
    expect(resource.property(:config).sensitive).to be true
  end

  it 'rejects an empty name' do
    expect {
      described_class.new(name: '')
    }.to raise_error(Puppet::ResourceError, %r{name must be a non-empty string})
  end

  it 'accepts an absolute private_key_file' do
    resource = described_class.new(name: 'example', config: {}, private_key_file: '/root/.ssh/id_ed25519')
    expect(resource[:private_key_file]).to eq('/root/.ssh/id_ed25519')
  end

  it 'rejects a relative private_key_file' do
    expect {
      described_class.new(name: 'example', config: {}, private_key_file: 'id_ed25519')
    }.to raise_error(Puppet::ResourceError, %r{private_key_file must be an absolute path})
  end

  it 'rejects private_key_file combined with private-key in config' do
    expect {
      described_class.new(name: 'example', config: { 'private-key' => 'key' }, private_key_file: '/root/.ssh/id_ed25519')
    }.to raise_error(Puppet::ResourceError, %r{must not be combined})
  end

  it 'autorequires the private key file' do
    catalog = Puppet::Resource::Catalog.new
    key_file = Puppet::Type.type(:file).new(name: '/root/.ssh/id_ed25519', ensure: 'file')
    transport = described_class.new(name: 'example', config: {}, private_key_file: '/root/.ssh/id_ed25519')
    catalog.add_resource(key_file, transport)
    expect(transport.autorequire.map { |rel| rel.source.ref }).to eq(['File[/root/.ssh/id_ed25519]'])
  end

  describe 'config insync?' do
    let(:tmpdir) { Dir.mktmpdir }
    let(:path) { File.join(tmpdir, 'id_ed25519') }
    let(:config) { { 'type' => 'ssh' } }

    before(:each) do
      File.write(path, "key\n")
    end

    after(:each) do
      FileUtils.remove_entry(tmpdir)
    end

    it 'compares the config including the content of private_key_file' do
      resource = described_class.new(name: 'example', config: config, private_key_file: path)
      expect(resource.property(:config).insync?(config.merge('private-key' => "key\n"))).to be true
    end

    it 'detects a changed private key file' do
      resource = described_class.new(name: 'example', config: config, private_key_file: path)
      expect(resource.property(:config).insync?(config.merge('private-key' => "old\n"))).to be false
    end

    it 'compares the plain config without private_key_file' do
      resource = described_class.new(name: 'example', config: config)
      expect(resource.property(:config).insync?(config)).to be true
    end
  end

  describe 'host_key_lookup' do
    let(:config) { { 'type' => 'ssh', 'hostname' => 'backup.example.com' } }

    it 'defaults to false' do
      expect(resource[:host_key_lookup]).to be false
    end

    it 'rejects host_key_lookup combined with host-key in config' do
      expect {
        described_class.new(name: 'example', config: config.merge('host-key' => 'ssh-ed25519 AAAA'), host_key_lookup: true)
      }.to raise_error(Puppet::ResourceError, %r{must not be combined})
    end

    it 'compares the config including the looked up host key' do
      resource = described_class.new(name: 'example', config: config, host_key_lookup: true)
      allow(PuppetX::Zettarepl::HostKey).to receive(:merge).and_return(config.merge('host-key' => 'ssh-ed25519 AAAA'))
      expect(resource.property(:config).insync?(config.merge('host-key' => 'ssh-ed25519 AAAA'))).to be true
    end
  end
end
