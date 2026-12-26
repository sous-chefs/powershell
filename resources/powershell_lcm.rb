# frozen_string_literal: true

provides :powershell_lcm
unified_mode true

property :manage_prerequisites, [true, false], default: true
property :script_timeout, Integer, callbacks: { 'must be positive' => ->(value) { value > 0 } }
property :temp_dir, String, default: lazy { "#{Chef::Config[:file_cache_path]}\\lcm_mof" }
property :config_mode, String, default: 'ApplyOnly'
property :reboot_node, [true, false], default: false
property :refresh_mode, String, default: 'Push'
property :disabled_refresh_mode, String, default: 'Disabled'

default_action :enable

action_class do
  include Powershell::Helpers

  def powershell_boolean(value)
    value ? '$true' : '$false'
  end

  def enable_lcm_code
    <<~EOH

      Configuration EnableLCM
      {
        Node "localhost"
        {
          LocalConfigurationManager
          {
            ConfigurationMode = "#{new_resource.config_mode}"
            RebootNodeIfNeeded = #{powershell_boolean(new_resource.reboot_node)}
            RefreshMode = "#{new_resource.refresh_mode}"
          }
        }
      }

      EnableLCM -OutputPath "#{new_resource.temp_dir}"

      Set-DscLocalConfigurationManager -Path "#{new_resource.temp_dir}"
    EOH
  end

  def enable_lcm_guard
    <<~EOH
      $LCM = (Get-DscLocalConfigurationManager)
      $LCM.ConfigurationMode -eq "#{new_resource.config_mode}" -and
        $LCM.RefreshMode -eq "#{new_resource.refresh_mode}" -and
        $LCM.RebootNodeIfNeeded -eq #{powershell_boolean(new_resource.reboot_node)}
    EOH
  end

  def disable_lcm_code
    <<~EOH

      Configuration DisableLCM
      {
        Node "localhost"
        {
          LocalConfigurationManager
          {
            RefreshMode = "#{new_resource.disabled_refresh_mode}"
          }
        }
      }

      DisableLCM -OutputPath "#{new_resource.temp_dir}"

      Set-DscLocalConfigurationManager -Path "#{new_resource.temp_dir}"
    EOH
  end

  def disable_lcm_guard
    <<~EOH
      $LCM = (Get-DscLocalConfigurationManager)
      $LCM.RefreshMode -eq "#{new_resource.disabled_refresh_mode}"
    EOH
  end

  def apply_lcm(script_name, script_code, guard)
    directory 'Creating temporary directory to store LCM MOF files' do
      path new_resource.temp_dir
      guard_interpreter :powershell_script
      action :create
      not_if guard
    end

    directory 'Deleting temporary directory which stored LCM MOF files' do
      path new_resource.temp_dir
      recursive true
      action :nothing
    end

    powershell_script script_name do
      code script_code
      timeout new_resource.script_timeout if new_resource.script_timeout
      not_if guard
      notifies :delete, 'directory[Deleting temporary directory which stored LCM MOF files]', :immediately
    end
  end
end

action :enable do
  unless platform_family?('windows')
    Chef::Log.warn('LCM configuration can only be executed on the Windows platform.')
    return
  end

  powershell_dsc 'default' if new_resource.manage_prerequisites
  apply_lcm('Configure and Enable LCM', enable_lcm_code, enable_lcm_guard)
end

action :disable do
  unless platform_family?('windows')
    Chef::Log.warn('LCM configuration can only be executed on the Windows platform.')
    return
  end

  if new_resource.manage_prerequisites
    powershell_wmf '5.1'
    powershell_dsc 'default'
  end
  apply_lcm('Disable LCM', disable_lcm_code, disable_lcm_guard)
end
