# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'puppet_x/zettarepl/private_key_file'

describe PuppetX::Zettarepl::PrivateKeyFile do
  let(:tmpdir) { Dir.mktmpdir }
  let(:path) { File.join(tmpdir, 'id_ed25519') }
  let(:config) { { 'type' => 'ssh', 'hostname' => 'backup.example.com' } }

  after(:each) do
    FileUtils.remove_entry(tmpdir)
  end

  it 'returns the config unchanged without a path' do
    expect(described_class.merge(config, nil)).to eq(config)
  end

  it 'adds the content of the file as private-key' do
    File.write(path, "-----BEGIN OPENSSH PRIVATE KEY-----\nkey\n-----END OPENSSH PRIVATE KEY-----\n")
    expect(described_class.merge(config, path)).to eq(config.merge('private-key' => File.read(path)))
  end

  it 'fails if the file cannot be read' do
    expect { described_class.merge(config, path) }.to raise_error(Puppet::Error, %r{Unable to read private key file})
  end
end
