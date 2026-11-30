function _fzf_complete_kill --description 'Complete kill PIDs with searchable TCP listening ports'
    set -l token (commandline --current-token)
    if string match --quiet --regex '^[-%]' -- "$token"
        # Keep Fish signal and job completions; fzf guards custom-hook recursion.
        fzf_complete
        return
    end
    if not command --query lsof
        printf 'Port-aware kill completion requires lsof.\n' >&2
        commandline -f repaint
        return 1
    end

    begin
        # No sudo: only expose listeners visible to the current user.
        command lsof -nP -iTCP -sTCP:LISTEN -Fpn 2>/dev/null
        printf '__PROCESSES__\n'
        command ps -ww -axo pid=,comm=
    end | command awk '
        $0 == "__PROCESSES__" { processes = 1; next }
        !processes && /^p/ { pid = substr($0, 2); next }
        !processes && /^n/ {
            port = $0
            sub(/^.*:/, "", port)
            if (!seen[pid, port]++) {
                ports[pid] = ports[pid] (ports[pid] == "" ? "" : ",") port
            }
            next
        }
        processes {
            pid = $1
            sub(/^[[:space:]]*[0-9]+[[:space:]]+/, "")
            sub(/^.*\//, "")
            printf "%-8s %-18s %s\n", pid, (ports[pid] == "" ? "—" : ports[pid]), $0
        }
    ' | fzf_complete --query="$token" --delimiter='[[:space:]]+' --accept-nth=1 \
        --header='PID      TCP LISTEN PORTS   COMMAND'
end
