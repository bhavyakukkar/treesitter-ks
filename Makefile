BUILD ?= build

# commands
tests: ${BUILD}/test-json ${BUILD}/test-c
run-tests: ${BUILD}/test-json ${BUILD}/test-c
	${BUILD}/test-json
	${BUILD}/test-c
clean:
	rm -rf ${BUILD}

# tests
## 1. json
${BUILD}/test-json.c: test/json.ks src/*
	mkdir -p ${BUILD}
	kast compile --target c --output $@ $<
${BUILD}/test-json: ${BUILD}/test-json.c
	${CC} ${CFLAGS} $< ${KAST_C_SRC} ${TS_LIB} ${TS_GRAMMAR_JSON_O} -o $@
## 2. c
${BUILD}/test-c.c: test/c.ks src/*
	mkdir -p ${BUILD}
	kast compile --target c --output $@ $<
${BUILD}/test-c: ${BUILD}/test-c.c
	${CC} ${CFLAGS} $< ${KAST_C_SRC} ${TS_LIB} ${TS_GRAMMAR_C_O} -o $@

