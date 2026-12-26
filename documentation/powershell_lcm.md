# powershell_lcm

Configures the Windows Local Configuration Manager for Desired State Configuration.

## Actions

| Action | Description |
| -------- | ------------- |
| `:enable` | Generates and applies an LCM configuration (default) |
| `:disable` | Disables LCM refresh mode |

## Properties

| Property | Type | Default | Description |
| ---------- | ------ | --------- | ------------- |
| `name` | String | name property | Resource name |
| `temp_dir` | String | cached path | Temporary directory used for generated MOF files |
| `config_mode` | String | `'ApplyOnly'` | LCM configuration mode |
| `reboot_node` | Boolean | `false` | Whether DSC is allowed to reboot the node |
| `refresh_mode` | String | `'Push'` | Refresh mode used by `:enable` |
| `disabled_refresh_mode` | String | `'Disabled'` | Refresh mode used by `:disable` |

## Examples

```ruby
powershell_lcm 'default'
```

```ruby
powershell_lcm 'default' do
  action :disable
end
```

## Convergence and temporary files

Both actions check current LCM state in PowerShell before creating the
workspace. Enable also checks `RebootNodeIfNeeded`. Disable now cleans up
only after applying a change. Use a dedicated, access-controlled `temp_dir`
because Chef removes this directory recursively after successful application.
The resource no longer grants Everyone read access to generated MOF files.

Set `manage_prerequisites false` to skip WMF and DSC setup on prepared hosts.
Set `script_timeout` to a positive number of seconds to override the Chef
PowerShell script timeout for either action.
