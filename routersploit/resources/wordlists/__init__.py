import os

# Get the directory where this __init__.py file is located
_wordlists_dir = os.path.dirname(os.path.abspath(__file__))

defaults = 'file://' + os.path.join(_wordlists_dir, 'defaults.txt')
passwords = 'file://' + os.path.join(_wordlists_dir, 'passwords.txt')
usernames = 'file://' + os.path.join(_wordlists_dir, 'usernames.txt')
snmp = 'file://' + os.path.join(_wordlists_dir, 'snmp.txt')
