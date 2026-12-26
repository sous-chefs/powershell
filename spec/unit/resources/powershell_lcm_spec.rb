# frozen_string_literal: true

require 'spec_helper'

describe 'powershell_lcm' do
  step_into :powershell_lcm
  platform 'windows', '2019'

  before do
    stub_command(<<~EOH).and_return(false)
      $LCM = (Get-DscLocalConfigurationManager)
      $LCM.ConfigurationMode -eq "ApplyOnly" -and
        $LCM.RefreshMode -eq "Push" -and
        $LCM.RebootNodeIfNeeded -eq $false
    EOH
    stub_command(<<~EOH).and_return(false)
      $LCM = (Get-DscLocalConfigurationManager)
      $LCM.RefreshMode -eq "Disabled"
    EOH
  end

  context 'with action :enable' do
    recipe do
      powershell_lcm 'default'
    end

    it { is_expected.to create_powershell_dsc('default') }
    it do
      is_expected.to create_directory('Creating temporary directory to store LCM MOF files').with(
        path: "#{Chef::Config[:file_cache_path]}\\lcm_mof"
      )
    end
    it { is_expected.to run_powershell_script('Configure and Enable LCM') }
  end

  context 'with action :disable' do
    recipe do
      powershell_lcm 'default' do
        action :disable
      end
    end

    it { is_expected.to install_powershell_wmf('5.1') }
    it { is_expected.to create_powershell_dsc('default') }
    it { is_expected.to run_powershell_script('Disable LCM') }
    it do
      script = chef_run.powershell_script('Disable LCM')
      expect(script).to notify('directory[Deleting temporary directory which stored LCM MOF files]').to(:delete).immediately
    end
    it { is_expected.to nothing_directory('Deleting temporary directory which stored LCM MOF files') }
  end

  context 'when LCM is already disabled' do
    before do
      stub_command(/RefreshMode -eq "Disabled"/).and_return(true)
    end

    recipe do
      powershell_lcm 'external' do
        manage_prerequisites false
        action :disable
      end
    end

    it { is_expected.not_to create_directory('Creating temporary directory to store LCM MOF files') }
    it { is_expected.not_to run_powershell_script('Disable LCM') }
    it { is_expected.not_to install_powershell_wmf('5.1') }
    it { is_expected.not_to create_powershell_dsc('default') }
  end

  context 'with externally managed prerequisites and reboot drift' do
    before do
      stub_command(/RebootNodeIfNeeded -eq \$true/).and_return(false)
    end

    recipe do
      powershell_lcm 'external' do
        manage_prerequisites false
        reboot_node true
        script_timeout 120
      end
    end

    it { is_expected.not_to create_powershell_dsc('default') }
    it { is_expected.to run_powershell_script('Configure and Enable LCM').with(timeout: 120) }
    it do
      directory = chef_run.directory('Creating temporary directory to store LCM MOF files')
      expect(directory.guard_interpreter).to eq(:powershell_script)
      expect(Array(directory.rights)).to be_empty
    end
  end
end
