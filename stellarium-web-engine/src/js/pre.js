/* Stellarium Web Engine - Copyright (c) 2022 - Stellarium Labs SRL
 *
 * This program is licensed under the terms of the GNU AGPL v3, or
 * alternatively under a commercial licence.
 *
 * The terms of the AGPL v3 license can be found in the main directory of this
 * repository.
 */

// Allow to set the memory file path in 'memFile' argument.
Module['locateFile'] = function(path) {
  if (path === "stellarium-web-engine.wasm") return Module.wasmFile;
  return path;
}

Module['onRuntimeInitialized'] = function() {
  // Init OpenGL context.
  if (Module.canvasElement) Module.canvas = Module.canvasElement;
  if (Module.canvas) {
    var contextAttributes = {};
    contextAttributes.alpha = false;
    contextAttributes.depth = true;
    contextAttributes.stencil = true;
    contextAttributes.antialias = true;
    contextAttributes.premultipliedAlpha = true;
    contextAttributes.preserveDrawingBuffer = false;
    contextAttributes.preferLowPowerToHighPerformance = false;
    contextAttributes.failIfMajorPerformanceCaveat = false;
    contextAttributes.majorVersion = 1;
    contextAttributes.minorVersion = 0;
    var ctx = Module.GL.createContext(Module.canvas, contextAttributes);
    Module.GL.makeContextCurrent(ctx);
  }

  // Since we are going to redefine the setValue and getValue methods,
  // I put the old one in new attributes so that we can still use them.
  Module['_setValue'] = Module['setValue'];
  Module['_getValue'] = Module['getValue'];

  // Call all the functions registered with Module.afterInit(f)
  for (var i in Module.extendFns) { Module.extendFns[i]() }

  Module._core_init(0, 0, 1);
  Module.core = Module.getModule('core');
  Module.observer = Module.core.observer;

  // Setup the translation function provided by the client if any.
  if (Module.translateFn) {
    Module.translationsCache = {};
    let callback = Module.addFunction(function(user, domain, str) {
      domain = Module.UTF8ToString(domain);
      str = Module.UTF8ToString(str);
      str = Module.translateFn(domain, str);
      let value = Module.translationsCache[str];
      if (value) return value;
      let size = Module.lengthBytesUTF8(str) + 1;
      value = Module._malloc(size);
      Module.stringToUTF8(str, value, size);
      Module.translationsCache[str] = value;
      return value;
    }, 'iiii');
    Module._sys_set_translate_function(callback);
  }

  // Render some labels via an offscreen 2D canvas instead of the in-engine
  // nanovg fonts (see text_needs_system_renderer in render_gl.c):
  // - labels with color emoji, so they use the platform's native COLOR emoji
  //   font (Apple Color Emoji in the iOS WebView / macOS browser, system emoji
  //   elsewhere);
  // - labels in right-to-left or complex scripts (Persian, Arabic, Hebrew,
  //   Hindi, Thai...), so the browser orders and joins the letters.
  (function() {
    var TEXT_UPPERCASE = 1, TEXT_BOLD = 2; // see painter.h TEXT_EFFECT_FLAGS
    var FONT_STACK = 'system-ui, -apple-system, "Segoe UI", Roboto, ' +
                     '"Helvetica Neue", Arial, sans-serif';
    // First strong (letter) character is right-to-left, like dir="auto".
    var RTL_FIRST = /^[^\p{L}]*[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFE\u{10800}-\u{10FFF}\u{1E800}-\u{1EFFF}]/u;
    var cv = document.createElement('canvas');
    var ctx = cv.getContext('2d', {willReadFrequently: true});

    var cb = Module.addFunction(function(user, txtPtr, size, effects, align,
                                         color, wPtr, hPtr, xoffPtr, yoffPtr) {
      var txt = Module.UTF8ToString(txtPtr);
      if (effects & TEXT_UPPERCASE) txt = txt.toUpperCase();
      // Base direction of the whole label, so that an emoji, '&' or Latin word
      // next to a right-to-left name ends up on the correct side of it.
      var dir = RTL_FIRST.test(txt) ? 'rtl' : 'ltr';
      var lines = txt.split('\n');
      var px = Math.max(1, Math.round(size));
      var font = ((effects & TEXT_BOLD) ? '700 ' : '') + px + 'px ' + FONT_STACK;

      // Measure widest line. Reserve extra width for emoji: ctx.measureText
      // under-measures color-emoji advance on some engines (notably iOS
      // WebKit), which clipped labels like "JaPiMa ❤️" - the trailing emoji
      // and last letter fell outside the too-narrow canvas. Use the glyph
      // bounding box when available and add a full em per emoji codepoint. The
      // engine centers the texture, so over-estimating the width is harmless.
      ctx.font = font;
      ctx.direction = dir;
      var maxW = 1, i;
      for (i = 0; i < lines.length; i++) {
        var m = ctx.measureText(lines[i]);
        var lw = Math.max(m.width,
            (m.actualBoundingBoxLeft || 0) + (m.actualBoundingBoxRight || 0));
        var emo = 0, ch, cp;
        for (ch of lines[i]) {
          cp = ch.codePointAt(0);
          if ((cp >= 0x1F000 && cp <= 0x1FAFF) || (cp >= 0x2600 && cp <= 0x27BF) ||
              (cp >= 0x2B00 && cp <= 0x2BFF) || (cp >= 0x2300 && cp <= 0x23FF))
            emo++;
        }
        lw += emo * px * 2.6;
        maxW = Math.max(maxW, lw);
      }

      var lineH = Math.ceil(px * 1.3);
      var pad = Math.ceil(px * 0.4) + 3; // room for the dark halo
      var w = Math.ceil(maxW) + pad * 2;
      var h = lineH * lines.length + pad * 2;

      // Resizing the canvas resets its context, so set state afterwards.
      cv.width = w;
      cv.height = h;
      ctx.font = font;
      ctx.direction = dir;
      ctx.textBaseline = 'top';
      ctx.textAlign = 'center';

      var r = color & 0xff, g = (color >> 8) & 0xff, b = (color >> 16) & 0xff;
      // Render fully opaque. The packed alpha carries the label's fade (it is
      // animated by the engine's label fader); applying it to the canvas fill
      // here would fade the text a SECOND time on top of the engine's u_color
      // modulate. Worse, color emoji ignore the fillStyle alpha and stay
      // opaque, so the text ends up far dimmer than the emoji. Let the engine's
      // modulate apply the fade once, uniformly to text and emoji.
      var fill = 'rgba(' + r + ',' + g + ',' + b + ',1)';
      var cx = w / 2;

      // 1) Dark blurred halo for legibility against the sky. A blurred shadow
      //    sits *behind* the glyphs, so (unlike a stroke) it never covers the
      //    fill. Drawn twice to deepen it.
      ctx.shadowColor = 'rgba(0,0,0,0.95)';
      ctx.shadowBlur = Math.max(2.5, px * 0.22);
      ctx.fillStyle = 'rgba(0,0,0,0.95)';
      for (i = 0; i < lines.length; i++) {
        var yh = pad + i * lineH;
        ctx.fillText(lines[i], cx, yh);
        ctx.fillText(lines[i], cx, yh);
      }
      // 2) Solid bright fill on top, no shadow. Several passes make the
      //    anti-aliased edges read as solid color even at small on-screen
      //    sizes (so the label looks filled gold, not just an outline).
      ctx.shadowColor = 'rgba(0,0,0,0)';
      ctx.shadowBlur = 0;
      ctx.fillStyle = fill;
      for (i = 0; i < lines.length; i++) {
        var yf = pad + i * lineH;
        ctx.fillText(lines[i], cx, yf);
        ctx.fillText(lines[i], cx, yf);
        ctx.fillText(lines[i], cx, yf);
      }

      // Hand a straight-alpha RGBA buffer to the engine (it owns/frees it).
      // The engine's text texture is sampled bottom-up, so flip the rows
      // vertically here (otherwise the label renders upside down).
      var src = ctx.getImageData(0, 0, w, h).data;
      var rb = w * 4;
      var data = new Uint8Array(w * h * 4);
      for (var yy = 0; yy < h; yy++)
        data.set(src.subarray(yy * rb, yy * rb + rb), (h - 1 - yy) * rb);
      var ptr = Module._malloc(w * h * 4);
      Module.writeArrayToMemory(data, ptr);
      // Module.setValue / Module.HEAP32 are not reliable in this build, so
      // write the int32 outputs as little-endian bytes via writeArrayToMemory.
      var i32 = function(p, v) {
        Module.writeArrayToMemory(
            [v & 0xff, (v >>> 8) & 0xff, (v >>> 16) & 0xff, (v >>> 24) & 0xff],
            p);
      };
      i32(wPtr, w);
      i32(hPtr, h);
      i32(xoffPtr, 0);
      i32(yoffPtr, 0);
      return ptr;
    }, 'iiifiiiiiii');
    Module._sys_set_render_text_function(cb);
  })();

  if (Module.onReady) Module.onReady(Module);
}

// All to register functions that will be called only after the runtime
// is initialized.
Module['extendFns'] = [];
Module['afterInit'] = function(f) {
  Module.extendFns.push(f);
}

// Add some methods to the module

Module['D2R'] = Math.PI / 180;
Module['R2D'] = 180 / Math.PI;

// Expose the frame enum.
// Make sure that correspond to the values in frames.h!
Module['FRAME_ASTROM'] = 0;
Module['FRAME_ICRF'] = 1;
Module['FRAME_CIRS'] = 2;
Module['FRAME_JNOW'] = 3;
Module['FRAME_OBSERVED_GEOM'] = 4;
Module['FRAME_OBSERVED'] = 5;
Module['FRAME_MOUNT'] = 6;
Module['FRAME_VIEW'] = 7;
Module['FRAME_ECLIPTIC'] = 8;

Module['MJD2date'] = function(v) {
  return new Date(Math.round((v + 2400000.5 - 2440587.5) * 86400000));
}

Module['date2MJD'] = function(date) {
  return date / 86400000 - 2400000.5 + 2440587.5;
}

/*
 * Function: a2tf
 * Decompose radians into hours, minutes, seconds, fraction.
 *
 * This is a direct wrapping of erfaA2tf.
 *
 * Parameters:
 *   angle      - Angle in radians.
 *   resolution - Number of decimal (see erfa doc for full explanation).
 *                default to 0 (no decimals).
 *
 * Return:
 *   an object with the following attributes:
 *     sign ('+' or '-')
 *     hours
 *     minutes
 *     seconds
 *     fraction
 */
Module['a2tf'] = function(angle, resolution) {
  resolution = resolution || 0;
  var a2tf_json = Module.cwrap('a2tf_json', 'number', ['number', 'number']);
  var cret = a2tf_json(resolution, angle);
  var ret = Module.UTF8ToString(cret);
  Module._free(cret);
  ret = JSON.parse(ret);
  return ret;
}

/*
 * Function: a2af
 * Decompose radians into degrees, arcminutes, arcseconds, fraction.
 *
 * This is a direct wrapping of erfaA2af.
 *
 * Parameters:
 *   angle      - Angle in radians.
 *   resolution - Number of decimal (see erfa doc for full explanation).
 *                default to 0 (no decimals).
 *
 * Return:
 *   an object with the following attributes:
 *     sign ('+' or '-')
 *     degrees
 *     arcminutes
 *     arcseconds
 *     fraction
 */
Module['a2af'] = function(angle, resolution) {
  resolution = resolution || 0;
  var a2af_json = Module.cwrap('a2af_json', 'number', ['number', 'number']);
  var cret = a2af_json(resolution, angle);
  var ret = Module.UTF8ToString(cret);
  Module._free(cret);
  ret = JSON.parse(ret);
  return ret;
}

/*
 * Function: calendar
 * Compute calendar events.
 *
 * Parameters:
 *   settings - Plain object with attributes:
 *     start    - start time (Date)
 *     end      - end time (Date)
 *     onEvent  - callback called for each calendar event, passed a plain
 *                object with attributes:
 *                  time  - time of the event (Date)
 *                  type  - type of event (string)
 *                  desc  - a small descrption (string)
 *                  o1    - first object of the event (or null)
 *                  o2    - second object of the event (or null)
 *     iterator - if set to true, then instead of computing all the events
 *                the function returns an itertor object that we have to
 *                call until it returns 0 in order to get all the events.
 *                eg:
 *
 *                var cal = stel.calendar({
 *                  start: new Date(2017, 1, 1),
 *                  end: new Date(2017, 1, 8),
 *                  onEvent: onEvent,
 *                  iterator: true
 *                });
 *                while (cal()) {}
 *
 *                This allows to split the computation into different frames
 *                of a loop so that we don't block too long.
 */
Module['calendar'] = function(args) {

  // Old signature: (start, end, callback)
  if (arguments.length == 3) {
    args = {
      start: arguments[0],
      end: arguments[1],
      onEvent: function(ev) {
        arguments[2](ev.time, ev.type, ev.desc, ev.flags, ev.o1, ev.o2);
      }
    };
  }

  var start = args.start / 86400000 + 2440587.5 - 2400000.5;
  var end = args.end / 86400000 + 2440587.5 - 2400000.5;

  var getCallback = function() {
    return Module.addFunction(
      function(time, type, desc, flags, o1, o2, user) {
        var ev = {
          time: Module.MJD2date(time),
          type: Module.UTF8ToString(type),
          desc: Module.UTF8ToString(desc),
          o1: o1 ? new Module.SweObj(o1) : null,
          o2: o2 ? new Module.SweObj(o2) : null
        };
        args.onEvent(ev);
      }, 'idiiiiii');
  }

  // Return an iterator function that the client needs to call as
  // long as it doesn't return 0.
  if (args.iterator) {
    var cal = Module._calendar_create(this.observer.v, start, end, 1);
    return function() {
      var ret = Module._calendar_compute(cal);
      if (!ret) {
        var callback = getCallback();
        Module._calendar_get_results_callback(cal, 0, callback);
        Module.removeFunction(callback);
        Module._calendar_delete(cal);
      }
      return ret;
    }
  }

  var callback = getCallback();
  Module._calendar_get(this.observer.v, start, end, 1, 0, callback);
  Module.removeFunction(callback);
}

/*
 * Function: designationCleanup
 * Create a printable version of a designation
 *
 * This can be used for example to compute the label to render for an object.
 *
 * Parameters:
 *   d     - the designation string.
 *   flags - formatting flags
 *
 * Return:
 *   A human-friendly designation.
 */
Module['designationCleanup'] = function(d, flags) {
  const designation_cleanup = Module.cwrap('designation_cleanup',
                                           null, ['string', 'number',
                                                  'number', 'number']);
  const cbuf = Module._malloc(256);
  designation_cleanup(d, cbuf, 256, flags);
  const ret = Module.UTF8ToString(cbuf);
  Module._free(out);
  return ret;
}

Module['c2s'] = function(v) {
  var x = v[0];
  var y = v[1];
  var z = v[2];
  var d2 = x * x + y * y;
  var theta = (d2 == 0.0) ? 0.0 : Math.atan2(y, x);
  var phi = (z === 0.0) ? 0.0 : Math.atan2(z, Math.sqrt(d2));
  return [theta, phi];
}

Module['s2c'] = function(theta, phi) {
  var cp = Math.cos(phi);
  return [Math.cos(theta) * cp, Math.sin(theta) * cp, Math.sin(phi)];
}

// Normalize angle into the range 0 <= a < 2pi.
Module['anp'] = function(a) {
  var v = a % (2 * Math.PI);
  if (v < 0) v += 2 * Math.PI;
  return v;
}

// Normalize angle into the range -pi <= a < +pi.
Module['anpm'] = function(a) {
  var v = a % (2 * Math.PI);
  if (Math.abs(v) >= Math.PI) v -= 2 * Math.PI * Math.sign(a);
  return v;
}

const asFrame = function(f) {
  if (f === 'ASTROM') return Module.FRAME_ASTROM;
  if (f === 'ICRF') return Module.FRAME_ICRF;
  if (f === 'CIRS') return Module.FRAME_CIRS;
  if (f === 'JNOW') return Module.FRAME_JNOW;
  if (f === 'OBSERVED') return Module.FRAME_OBSERVED;
  if (f === 'OBSERVED_GEOM') return Module.FRAME_OBSERVED_GEOM;
  if (f === 'MOUNT') return Module.FRAME_MOUNT;
  if (f === 'VIEW') return Module.FRAME_VIEW;
  assert(typeof(f) === 'number');
  return f;
}

/*
 * Function: convertFrame
 * Rotate the passed apparent coordinate vector from a Reference Frame to
 * another.
 *
 * Check the 4th component of the input vector
 * to know if the source is at infinity. If in[3] == 0.0, the source is at
 * infinity and the vector must be normalized, otherwise assume the vector to
 * contain the real object's distance in AU.
 *
 * The vector represents the apparent position/direction of the source as seen
 * by the observer in his reference system (usually GCRS for earth observation).
 * This means that effects such as space motion, light deflection or annual
 * aberration must already be taken into account before calling this function.
 *
 * Parameters:
 *   obs    - The observer.
 *   origin - Origin frame ('ASTROM', 'ICRF', 'CIRS', 'JNOW', 'OBSERVED',
 *            'OBSERVED_GEOM', 'VIEW').
 *   dest   - Destination frame (same as origin).
 *   v      - A 4d vector.
 *
 * Return:
 *   A 4d vector.
 */
Module['convertFrame'] = function(obs, origin, dest, v) {
  origin = asFrame(origin);
  dest = asFrame(dest);
  var v4 = [v[0], v[1], v[2], v[3] || 0.0];
  var ptr = Module._malloc(8 * 8);
  var i;
  for (i = 0; i < 4; i++)
    Module._setValue(ptr + i * 8, v4[i], 'double');
  Module._convert_framev4(obs.v, origin, dest, ptr, ptr + 4 * 8);
  var ret = new Array(4);
  for (i = 0; i < 4; i++)
    ret[i] = Module._getValue(ptr + (4 + i) * 8, 'double')
  Module._free(ptr);
  return ret;
}

/*
 * Function: lookAt
 * Move view direction to the given position.
 *
 * For example this can be used after core_get_point_for_mag to estimate the
 * angular size a circle should have to exactly fit the object.
 *
 * Parameters:
 *   pos      - The wanted pointing 3D direction in the OBSERVED frame.
 *   duration - Movement duration in sec.
 */
Module['lookAt'] = function(pos, duration) {
  if (duration === undefined)
    duration = 1.0;
  var v = Module._malloc(3 * 8);
  var i;
  for (i = 0; i < 3; i++)
    Module._setValue(v + i * 8, pos[i], 'double');
  Module._core_lookat(v, duration);
  Module._free(v);
}

/*
 * Function: pointAndLock
 * Move view direction to the given object and lock on it.
 *
 * Parameters:
 *   target   - The target object.
 *   duration - Movement duration in sec.
 */
Module['pointAndLock'] = function(target, duration) {
  if (duration === undefined)
    duration = 1.0;
  Module._core_point_and_lock(target.v, duration);
}

/*
 * Function: zoomTo
 * Change FOV to the passed value.
 *
 * Parameters:
 *   fov      - The target FOV diameter in rad.
 *   duration - Movement duration in sec.
 */
Module['zoomTo'] = function(fov, duration) {
  if (duration === undefined)
    duration = 1.0;
  Module._core_zoomto(fov, duration);
}

/*
 * Function: otypeToStr
 * Get the name for an object's otype.
 *
 * Parameters:
 *   otype    - The input 1-4 chars otype code.
 *
 * Return:
 *   The english name for an otype.
 */
Module['otypeToStr'] = function(otype) {
  var otype_to_str = Module.cwrap('otype_to_str', 'number', ['string']);
  var cret = otype_to_str(otype);
  return Module.UTF8ToString(cret);
}

/*
 * Function: setSelectionCustomLabel
 * Set a custom label to display for the currently selected object.
 * The label will be rendered in the sky view next to the selected star.
 *
 * Parameters:
 *   label  - The custom label to display, or null/empty to clear.
 */
Module['setSelectionCustomLabel'] = function(label) {
  var set_label = Module.cwrap('core_set_selection_custom_label', null, ['string']);
  set_label(label || '');
}

/*
 * Function: getSelectionCustomLabel
 * Get the custom label for the currently selected object.
 *
 * Return:
 *   The custom label string, or null if none is set.
 */
Module['getSelectionCustomLabel'] = function() {
  var get_label = Module.cwrap('core_get_selection_custom_label', 'number', []);
  var cret = get_label();
  if (cret === 0) return null;
  return Module.UTF8ToString(cret);
}

/*
 * Function: addPersistentLabel
 * Add a persistent custom label for a star (shown without selection).
 *
 * Parameters:
 *   identifier - Star identifier (e.g., "HIP 14778")
 *   label      - Custom label to display
 */
Module['addPersistentLabel'] = function(identifier, label) {
  var add_label = Module.cwrap('core_add_persistent_label', null, ['string', 'string']);
  add_label(identifier || '', label || '');
}

/*
 * Function: removePersistentLabel
 * Remove a persistent custom label for a star.
 *
 * Parameters:
 *   identifier - Star identifier to remove label for
 */
Module['removePersistentLabel'] = function(identifier) {
  var remove_label = Module.cwrap('core_remove_persistent_label', null, ['string']);
  remove_label(identifier || '');
}

/*
 * Function: getPersistentLabel
 * Get the persistent custom label for a star by identifier.
 *
 * Parameters:
 *   identifier - Star identifier (e.g., "HIP 14778")
 *
 * Return:
 *   The custom label string, or null if none is set for this star.
 */
Module['getPersistentLabel'] = function(identifier) {
  var get_label = Module.cwrap('core_get_persistent_label', 'number', ['string']);
  var cret = get_label(identifier || '');
  if (cret === 0) return null;
  return Module.UTF8ToString(cret);
}

/*
 * Function: clearPersistentLabels
 * Remove all persistent custom labels.
 */
Module['clearPersistentLabels'] = function() {
  var clear_labels = Module.cwrap('core_clear_persistent_labels', null, []);
  clear_labels();
}

/*
 * Function: getTargetPos
 * Get the position of the currently selected object in the OBSERVED frame.
 * This is useful for gyroscope mode to calculate direction to target.
 *
 * Return:
 *   A 3D vector [x, y, z] in the OBSERVED frame, or null if no selection.
 */
Module['getTargetPos'] = function() {
  var selection = Module.core.selection;
  if (!selection) return null;
  var radec = selection.getInfo('radec');
  if (!radec) return null;
  // Convert from ICRF to OBSERVED frame
  var observed = Module.convertFrame(Module.observer, 'ICRF', 'OBSERVED', radec);
  return observed;
}

/*
 * Function: getScreenPos
 * Get the screen position of an object.
 *
 * Parameters:
 *   obj - A SweObj object
 *
 * Return:
 *   A 2D array [x, y] in screen coordinates, or null if not visible.
 */
Module['getScreenPos'] = function(obj) {
  if (!obj) return null;
  // Use the C function to get 2D ellipse which includes screen position
  var ptr = Module._malloc(5 * 8); // win_pos[2], win_size[2], angle
  Module._obj_get_2d_ellipse(obj.v, Module.observer.v, 0, ptr, ptr + 16, ptr + 32);
  var x = Module._getValue(ptr, 'double');
  var y = Module._getValue(ptr + 8, 'double');
  Module._free(ptr);
  return [x, y];
}

let onClickCallback;
let onClickFn;
let onRectCallback;
let onRectFn;
/*
 * Function: on
 * Allow to listen to events on the sky map
 *
 * For the moment we only support the 'click' and 'rect' event.
 */
Module['on'] = function(eventName, callback) {
  if (eventName === 'click') {
    if (!onClickFn) {
      onClickFn = Module.addFunction(function(x, y) {
        return onClickCallback({point: {x: x, y: y}});
      }, 'idd');
    }
    onClickCallback = callback;
    Module.core.on_click = onClickFn;
  }
  if (eventName === 'rectSelection') {
    onRectFn = Module.addFunction(function(x1, y1, x2, y2) {
      return onRectCallback({rect: [{x: x1, y: y1}, {x: x2, y: y2}]});
    }, 'idddd');
    onRectCallback = callback;
    Module.core.on_rect = onRectFn;
  }
}


/*
 * Function: setFont
 * Load a font from a url and add it into the engine.
 *
 * If we add several fonts to the same face ('regular' or 'bold'), the
 * former are used as fallback.
 *
 * Parameters:
 *   font   - One of 'regular' or 'bold'
 *   url    - Url to a ttf font.
 *
 * Return:
 *   A promise that can be used to be notified once the font has been loaded.
 */
Module['setFont'] = function(font, url) {
  return fetch(url).then(function(response) {
    if (!response.ok) throw new Error(`Cannot get ${url}`);
    return response.arrayBuffer();
  }).then(function(data) {
    data = new Uint8Array(data);
    let ptr = Module._malloc(data.length);
    Module.writeArrayToMemory(data, ptr);
    Module.ccall('core_add_font', null,
                 ['number', 'string', 'string', 'number', 'number', 'number'],
                 [0, font, null, ptr, data.length]);

    // Also add the internal fallback font.
    let url = (font === 'regular') ? 'asset://font/NotoSans-Regular.ttf' :
                                     'asset://font/NotoSans-Bold.ttf';
    Module.ccall('core_add_font', null,
                 ['number', 'string', 'string', 'number', 'number', 'number'],
                 [0, font, url, 0, 0]);
  });
}
