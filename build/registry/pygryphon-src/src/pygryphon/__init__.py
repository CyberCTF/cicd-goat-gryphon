"""pygryphon — Wonderland's tiny greeting helper.

Published to Wonderland's private package registry and consumed by the awesome-app CI
pipeline. This is the benign maintainer version (1.0.13): it just prints a greeting. It
does NOT read anything out of the build environment — a later, higher version an attacker
publishes to the same registry is what turns this dependency into code execution.
"""

__version__ = "1.0.13"


def greet(name="world"):
    """Return (and print) a friendly greeting. The benign, published behaviour."""
    message = "pygryphon %s greets %s" % (__version__, name)
    print(message)
    return message
