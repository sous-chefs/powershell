# frozen_string_literal: true

require 'spec_helper'

describe 'WMF installation controls' do
  step_into :powershell_wmf
  platform 'windows', '2012'

  before do
    allow(Powershell::VersionHelper).to receive(:powershell_version?).and_return(false)
  end

  context 'with external prerequisites' do
    recipe do
      node.automatic['platform_version'] = '6.1'
      powershell_wmf '4.0' do
        manage_dotnet false
        timeout 900
        reboot_mode 'delayed_reboot'
        reboot_reason 'Scheduled maintenance'
      end
    end

    it { is_expected.not_to include_recipe('ms_dotnet::ms_dotnet4') }
    it { is_expected.to install_windows_package('Windows Management Framework Core 4.0').with(timeout: 900) }
    it { expect(chef_run.reboot('powershell reboot').reason).to eq('Scheduled maintenance') }
  end

  context 'with an installed release' do
    before do
      allow(Powershell::VersionHelper).to receive(:powershell_version?).with('3.0').and_return(true)
    end

    recipe do
      node.automatic['platform_version'] = '6.1'
      powershell_wmf '3.0'
    end

    it { is_expected.not_to include_recipe('ms_dotnet::ms_dotnet4') }
    it { is_expected.not_to install_windows_package('Windows Management Framework Core 3.0') }
  end

  context 'requiring successful MSU installation' do
    recipe do
      node.automatic['platform_version'] = '6.1'
      powershell_wmf '5.1' do
        manage_dotnet false
        fail_on_msu_error true
      end
    end

    it { expect(chef_run.msu_package('Windows Management Framework Core 5.1').ignore_failure).to be(false) }
  end
end
