# powershell_wmf

Installs a legacy Windows Management Framework release when the target platform requires it.

## Actions

| Action | Description |
| -------- | ------------- |
| `:install` | Installs the requested WMF release (default) |

## Properties

| Property | Type | Default | Description |
| ---------- | ------ | --------- | ------------- |
| `version` | String | name property | WMF version to install (`2.0`, `3.0`, `4.0`, `5.1`) |
| `download_url` | String | computed | Override the Microsoft package URL |
| `checksum` | String | computed | Override the Microsoft package checksum |
| `package` | String | computed | Override the inner package name for zipped WMF archives |
| `timeout` | Integer | computed | Override the installer timeout |
| `dotnet_version` | String | computed | .NET Framework version requested from `ms_dotnet` |
| `reboot_mode` | String | `'no_reboot'` | Reboot strategy after installation |
| `reboot_delay_mins` | Integer | `0` | Delay, in minutes, for `delayed_reboot` requests |
| `reboot_timeout_seconds` | Integer | `10` | Delay used for delayed reboot requests |

## Examples

```ruby
powershell_wmf '5.1'
```

```ruby
powershell_wmf '4.0' do
  reboot_mode 'delayed_reboot'
  reboot_delay_mins 5
end
```

## Prerequisites and installation policy

For WMF 3.0 and newer, an installed version at or above the request skips
the entire installation, including .NET setup and reboot declarations.
WMF 2.0 still manages the optional Windows features separately.

- Set `manage_dotnet false` to manage .NET prerequisites externally.
- Supply a positive `timeout` in seconds for the 3.0, 4.0 or 5.1 installer.
- Set `fail_on_msu_error true` to stop on WMF 5.1 package errors. The
  default preserves the existing behaviour of ignoring MSU failures.
- Set `reboot_reason` to customise the message for a requested reboot.
  This property alone never requests a reboot.
