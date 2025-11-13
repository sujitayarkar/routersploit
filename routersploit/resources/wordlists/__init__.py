import sys

if sys.version_info >= (3, 9):
    from importlib.resources import files
else:
    try:
        from importlib_resources import files
    except ImportError:
        from importlib.resources import files


def _get_resource_path(filename):
    """Get the absolute path to a resource file."""
    resource = files(__name__).joinpath(filename)
    return str(resource)


defaults = 'file://' + _get_resource_path('defaults.txt')
passwords = 'file://' + _get_resource_path('passwords.txt')
usernames = 'file://' + _get_resource_path('usernames.txt')
snmp = 'file://' + _get_resource_path('snmp.txt')
