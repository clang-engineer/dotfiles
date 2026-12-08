#!/usr/bin/env python3
"""Exercise the rg-fzf shell transforms and output contract without a TTY."""
import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile


def mock_fzf():
    args = sys.argv[1:]
    bindings = [args[i + 1] for i, arg in enumerate(args[:-1]) if arg == '--bind']
    transforms = dict(item.split(':transform:', 1) for item in bindings if ':transform:' in item)
    cache = Path(os.environ['RG_FZF_PREV'])

    def transform(key, prompt, query):
        command = transforms[key].replace('{fzf:prompt}', shlex.quote(prompt)).replace('{q}', shlex.quote(query))
        return subprocess.check_output(['bash', '-c', command], text=True)

    def expected(flags, query_filter, prompt=None):
        prefix = f'change-prompt[{prompt}]+' if prompt else ''
        return (prefix + f'reload(rg {flags} --glob \'!.git\' --column --color=always --smart-case -- '
                '"$(cat "$RG_FZF_PREV")" || :)+search:' + query_filter)

    off = 'hidden:off ignored:off > '
    hidden = 'hidden:on ignored:off > '
    both = 'hidden:on ignored:on > '
    ignored = 'hidden:off ignored:on > '
    query = '  foo bar / needle  '
    assert transform('start,change', off, query) == expected('', 'needle')
    assert cache.read_text() == 'foo bar'
    assert transform('start,change', off, 'foo bar / other') == 'search:other'
    for key, before, after, flags in (
        ('H', off, hidden, '--hidden'),
        ('I', hidden, both, '--hidden --no-ignore'),
        ('H', both, ignored, ' --no-ignore'),
        ('I', ignored, off, ''),
    ):
        assert transform(key, before, query) == expected(flags, 'needle', after)
        assert cache.read_text() == 'foo bar'
    assert transform('start,change', off, '-foo') == expected('', '')
    assert cache.read_text() == '-foo'
    assert transform('start,change', off, '  a / b / c  ') == expected('', 'c')
    assert cache.read_text() == 'a / b'
    assert transform('start,change', off, '  word /') == expected('', '')
    assert cache.read_text() == 'word'
    right = args[args.index('--preview-window') + 1]
    assert f'ctrl-right:change-preview-window({right})+show-preview' in bindings
    if os.environ.get('MOCK_FZF_CANCEL'):
        sys.exit(130)
    sys.stdout.buffer.write(b"a file:1:2:foo\0a file:3:2:bar\0b'file:4:1:baz\0")


def main():
    script = Path(__file__).resolve().parents[1] / 'chezmoi/dot_local/bin/executable_rg-fzf'
    subprocess.run(['bash', '-n', str(script)], check=True)
    with tempfile.TemporaryDirectory() as directory:
        mock = Path(directory) / 'fzf'
        mock.symlink_to(Path(__file__).resolve())
        env = {**os.environ, 'PATH': directory + os.pathsep + os.environ['PATH'], 'TMPDIR': directory}
        env.pop('MOCK_FZF_CANCEL', None)
        for flags, expected in ((['--print0'], b"a file\0b'file\0"), ([], b"a file\nb'file\n")):
            result = subprocess.run(['bash', str(script), *flags], env=env, capture_output=True, check=True)
            assert result.stdout == expected, result.stdout
            assert sorted(p.name for p in Path(directory).iterdir()) == ['fzf']
        result = subprocess.run(['bash', str(script)], env={**env, 'MOCK_FZF_CANCEL': '1'}, capture_output=True)
        assert result.returncode == 130 and result.stdout == b'', result
        assert sorted(p.name for p in Path(directory).iterdir()) == ['fzf']
    print('rg-fzf: query/filter, visibility, preview, output and cancellation tests passed')


if __name__ == '__main__':
    if Path(sys.argv[0]).name == 'fzf':
        mock_fzf()
    else:
        main()
