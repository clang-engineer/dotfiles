function _fzf_complete_kill --description 'Complete kill PIDs with searchable TCP listening ports'
    set -l token (commandline --current-token)
    if string match --quiet --regex '^[-%]' -- "$token"
        # Keep Fish signal and job completions; fzf guards custom-hook recursion.
        fzf_complete
        return
    end
    command process-candidates | fzf_complete --query="$token" --delimiter='[[:space:]]+' --accept-nth=1 \
        --header='PID      TCP LISTEN PORTS   COMMAND'
end
