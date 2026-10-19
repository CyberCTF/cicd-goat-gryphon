"""awesome-app — Wonderland's production service.

It leans on the pygryphon helper for its greeting. Importing and calling the dependency runs
the dependency's own module code, which is the whole point of the CI build: whatever version of
pygryphon the registry serves is the code that runs here.
"""
import pygryphon


def main():
    pygryphon.greet("awesome-app")
    print("awesome-app build OK")


if __name__ == "__main__":
    main()
