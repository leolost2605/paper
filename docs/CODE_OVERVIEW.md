# Model
- `Database`: Database lol. The file format of paper is an sqlite db and this manages the interaction with it.
- `Content`: The content of a loaded note. It interacts with the Database and caches items (e.g. strokes, pdf pages) and manages the background, format, etc. It also manages the current state of the note like selection, undo stack, etc. However it doesn't cache anything that has to do with rendering.
- `Manipulation`: Tools etc.
- `Engine`: Where it comes together. You can load a tool and a content and it renders that and handles input. The engine class is the only class that gets accessed by the UI (apart from loading into the engine the UI doesn't interact with the tool and content). Everything goes through it.
- `Library`: File management for the library.
