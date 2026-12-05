# Clear exported assignments without executing the env file; does not restore old values.
# Select a file with navi (Ctrl+G), or pass its path explicitly.
function env_unset --description 'Clear variables listed as export NAME=value in a file'
    if test (count $argv) -ne 1
        printf '%s\n' 'Usage: env_unset FILE' >&2
        return 2
    end
    set --local __env_unset_file "$argv[1]"
    if not test -f "$__env_unset_file"; or not test -r "$__env_unset_file"
        printf '%s\n' 'env_unset: expected a readable file' >&2
        return 1
    end
    while read --local __env_unset_line
        set --local __env_unset_name (string match --regex --groups-only '^export ([A-Za-z_][A-Za-z0-9_]*)=' -- "$__env_unset_line")
        if test (count $__env_unset_name) -eq 1
            if set --query --global "$__env_unset_name"
                set --erase --global "$__env_unset_name"; or return
            end
        end
    end < "$__env_unset_file"
    return 0
end
