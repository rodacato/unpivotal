SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: unaccent; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS unaccent WITH SCHEMA public;


--
-- Name: EXTENSION unaccent; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION unaccent IS 'text search dictionary that removes accents';


--
-- Name: refuse_to_rewrite_history(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.refuse_to_rewrite_history() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    IF OLD.story_id::text = current_setting('unpivotal.purged_story', true)
      OR OLD.space_id::text = current_setting('unpivotal.purged_space', true) THEN
      RETURN OLD;
    END IF;
  END IF;
  RAISE EXCEPTION 'events are history: % is refused', TG_OP;
END
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: agent_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.agent_tokens (
    id bigint NOT NULL,
    agent_id bigint NOT NULL,
    digest character varying NOT NULL,
    computer character varying NOT NULL,
    last_used_at timestamp(6) without time zone,
    revoked_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    space_id bigint,
    project_id bigint,
    only_notes boolean DEFAULT false NOT NULL,
    can character varying[],
    CONSTRAINT agent_tokens_can CHECK ((can <@ ARRAY['notes'::character varying, 'bugs'::character varying, 'work'::character varying])),
    CONSTRAINT agent_tokens_one_scope CHECK (((space_id IS NULL) OR (project_id IS NULL)))
);


--
-- Name: agent_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.agent_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: agent_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.agent_tokens_id_seq OWNED BY public.agent_tokens.id;


--
-- Name: agents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.agents (
    id bigint NOT NULL,
    handle character varying NOT NULL,
    name character varying NOT NULL,
    tool character varying NOT NULL,
    role character varying,
    turned_off_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT agents_role CHECK (((role)::text = ANY (ARRAY[('implementation'::character varying)::text, ('review'::character varying)::text])))
);


--
-- Name: agents_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.agents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: agents_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.agents_id_seq OWNED BY public.agents.id;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: blockers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.blockers (
    id bigint NOT NULL,
    story_id bigint NOT NULL,
    reason character varying,
    ended_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    blocking_story_id bigint,
    CONSTRAINT blockers_are_a_sentence_or_a_story CHECK (((blocking_story_id IS NULL) <> (reason IS NULL))),
    CONSTRAINT blockers_are_another_story CHECK ((blocking_story_id <> story_id)),
    CONSTRAINT blockers_have_a_reason CHECK (((reason)::text ~ '[^[:space:]]'::text)),
    CONSTRAINT blockers_in_order CHECK ((ended_at >= created_at))
);


--
-- Name: blockers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.blockers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: blockers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.blockers_id_seq OWNED BY public.blockers.id;


--
-- Name: epics; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.epics (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    name character varying NOT NULL,
    description text DEFAULT ''::text NOT NULL,
    "position" integer NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: epics_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.epics_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: epics_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.epics_id_seq OWNED BY public.epics.id;


--
-- Name: events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.events (
    id bigint NOT NULL,
    space_id bigint NOT NULL,
    project_id bigint NOT NULL,
    story_id bigint NOT NULL,
    kind character varying NOT NULL,
    data jsonb DEFAULT '{}'::jsonb NOT NULL,
    actor character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.events_id_seq OWNED BY public.events.id;


--
-- Name: identities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.identities (
    id bigint NOT NULL,
    owner_id bigint NOT NULL,
    provider character varying NOT NULL,
    uid character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: identities_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.identities_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: identities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.identities_id_seq OWNED BY public.identities.id;


--
-- Name: images; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.images (
    id bigint NOT NULL,
    story_id bigint NOT NULL,
    filename character varying NOT NULL,
    content_type character varying NOT NULL,
    byte_size integer NOT NULL,
    data bytea NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: images_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.images_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: images_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.images_id_seq OWNED BY public.images.id;


--
-- Name: labels; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.labels (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    name text NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT labels_are_short CHECK ((char_length(name) <= 40)),
    CONSTRAINT labels_are_written_once CHECK (((name ~ '[^[:space:]]'::text) AND (name = lower(name)) AND (name !~ '[,:"]'::text)))
);


--
-- Name: labels_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.labels_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: labels_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.labels_id_seq OWNED BY public.labels.id;


--
-- Name: notes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notes (
    id bigint NOT NULL,
    story_id bigint NOT NULL,
    body text NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    lesson boolean DEFAULT false NOT NULL,
    review character varying,
    CONSTRAINT notes_have_a_body CHECK ((body ~ '[^[:space:]]'::text)),
    CONSTRAINT notes_review CHECK (((review)::text = ANY ((ARRAY['passes'::character varying, 'fails'::character varying, 'incomplete'::character varying])::text[])))
);


--
-- Name: notes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.notes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: notes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.notes_id_seq OWNED BY public.notes.id;


--
-- Name: owners; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.owners (
    id bigint NOT NULL,
    password_digest character varying NOT NULL,
    only_one boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    sidebar_folded boolean DEFAULT false NOT NULL,
    locale character varying DEFAULT 'es'::character varying NOT NULL,
    refresh_every integer DEFAULT 30 NOT NULL,
    CONSTRAINT owners_locale_is_known CHECK (((locale)::text = ANY (ARRAY[('es'::character varying)::text, ('en'::character varying)::text]))),
    CONSTRAINT owners_only_one CHECK (only_one),
    CONSTRAINT owners_refresh_every_is_known CHECK ((refresh_every = ANY (ARRAY[0, 15, 30, 60])))
);


--
-- Name: owners_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.owners_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: owners_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.owners_id_seq OWNED BY public.owners.id;


--
-- Name: project_logos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_logos (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    content_type character varying NOT NULL,
    byte_size integer NOT NULL,
    data bytea NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: project_logos_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_logos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_logos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_logos_id_seq OWNED BY public.project_logos.id;


--
-- Name: project_pauses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_pauses (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    paused_on date NOT NULL,
    resumed_on date,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT project_pauses_in_order CHECK ((resumed_on >= paused_on))
);


--
-- Name: project_pauses_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_pauses_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_pauses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_pauses_id_seq OWNED BY public.project_pauses.id;


--
-- Name: project_repositories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_repositories (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    address character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: project_repositories_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_repositories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_repositories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_repositories_id_seq OWNED BY public.project_repositories.id;


--
-- Name: projects; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.projects (
    id bigint NOT NULL,
    space_id bigint NOT NULL,
    name character varying NOT NULL,
    starting_velocity integer DEFAULT 5 NOT NULL,
    began_on date NOT NULL,
    open_panels character varying[] DEFAULT '{current,backlog,icebox}'::character varying[] NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    next_number integer DEFAULT 1 NOT NULL,
    archived_at timestamp(6) without time zone,
    language character varying DEFAULT 'es'::character varying NOT NULL,
    confidential boolean DEFAULT false NOT NULL,
    mark_letters character varying,
    mark_color character varying,
    logo_version character varying,
    CONSTRAINT projects_language CHECK (((language)::text = ANY ((ARRAY['es'::character varying, 'en'::character varying])::text[]))),
    CONSTRAINT projects_starting_velocity CHECK (((starting_velocity >= 1) AND (starting_velocity <= 100)))
);


--
-- Name: projects_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.projects_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: projects_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.projects_id_seq OWNED BY public.projects.id;


--
-- Name: replaced_texts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.replaced_texts (
    id bigint NOT NULL,
    story_id bigint NOT NULL,
    event_id bigint NOT NULL,
    body text NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: replaced_texts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.replaced_texts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: replaced_texts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.replaced_texts_id_seq OWNED BY public.replaced_texts.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessions (
    id bigint NOT NULL,
    owner_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: sessions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sessions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sessions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sessions_id_seq OWNED BY public.sessions.id;


--
-- Name: spaces; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.spaces (
    id bigint NOT NULL,
    name character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: spaces_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.spaces_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: spaces_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.spaces_id_seq OWNED BY public.spaces.id;


--
-- Name: stories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stories (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    story_type character varying NOT NULL,
    title character varying NOT NULL,
    description text DEFAULT ''::text NOT NULL,
    state character varying DEFAULT 'unstarted'::character varying NOT NULL,
    list character varying NOT NULL,
    "position" integer DEFAULT 0 NOT NULL,
    estimate integer,
    rejection_reason text,
    accepted_on date,
    archived_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    number integer NOT NULL,
    release_on date,
    epic_id bigint,
    pull_request character varying,
    CONSTRAINT stories_accepted_on CHECK ((((state)::text = 'accepted'::text) = (accepted_on IS NOT NULL))),
    CONSTRAINT stories_estimate CHECK ((estimate = ANY (ARRAY[0, 1, 2, 3, 5, 8]))),
    CONSTRAINT stories_have_a_title CHECK (((title)::text ~ '[^[:space:]]'::text)),
    CONSTRAINT stories_in_progress_are_in_current CHECK ((((list)::text = 'current'::text) OR ((state)::text = 'unstarted'::text))),
    CONSTRAINT stories_list CHECK (((list)::text = ANY (ARRAY[('icebox'::character varying)::text, ('current'::character varying)::text, ('backlog'::character varying)::text]))),
    CONSTRAINT stories_only_features_have_points CHECK ((((story_type)::text = 'feature'::text) OR (estimate IS NULL))),
    CONSTRAINT stories_only_releases_have_a_date CHECK (((release_on IS NULL) OR ((story_type)::text = 'release'::text))),
    CONSTRAINT stories_plan_is_estimated CHECK ((((list)::text = 'icebox'::text) OR ((story_type)::text <> 'feature'::text) OR (estimate IS NOT NULL))),
    CONSTRAINT stories_pull_request_is_a_web_address CHECK ((((pull_request)::text ~ '^https?://'::text) AND (char_length((pull_request)::text) <= 500))),
    CONSTRAINT stories_state CHECK (((state)::text = ANY (ARRAY[('unstarted'::character varying)::text, ('started'::character varying)::text, ('finished'::character varying)::text, ('delivered'::character varying)::text, ('accepted'::character varying)::text]))),
    CONSTRAINT stories_type CHECK (((story_type)::text = ANY (ARRAY[('feature'::character varying)::text, ('bug'::character varying)::text, ('chore'::character varying)::text, ('release'::character varying)::text])))
);


--
-- Name: stories_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stories_id_seq OWNED BY public.stories.id;


--
-- Name: story_aliases; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.story_aliases (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    number integer NOT NULL,
    story_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: story_aliases_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.story_aliases_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: story_aliases_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.story_aliases_id_seq OWNED BY public.story_aliases.id;


--
-- Name: story_labels; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.story_labels (
    id bigint NOT NULL,
    story_id bigint NOT NULL,
    label_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: story_labels_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.story_labels_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: story_labels_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.story_labels_id_seq OWNED BY public.story_labels.id;


--
-- Name: tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tasks (
    id bigint NOT NULL,
    story_id bigint NOT NULL,
    body text NOT NULL,
    done boolean DEFAULT false NOT NULL,
    "position" integer NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT tasks_are_short CHECK ((char_length(body) <= 250)),
    CONSTRAINT tasks_have_a_body CHECK ((body ~ '[^[:space:]]'::text))
);


--
-- Name: tasks_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tasks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tasks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tasks_id_seq OWNED BY public.tasks.id;


--
-- Name: weeks_off; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.weeks_off (
    id bigint NOT NULL,
    starts_on date NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT weeks_off_start_on_monday CHECK ((EXTRACT(isodow FROM starts_on) = (1)::numeric))
);


--
-- Name: weeks_off_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.weeks_off_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: weeks_off_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.weeks_off_id_seq OWNED BY public.weeks_off.id;


--
-- Name: agent_tokens id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agent_tokens ALTER COLUMN id SET DEFAULT nextval('public.agent_tokens_id_seq'::regclass);


--
-- Name: agents id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agents ALTER COLUMN id SET DEFAULT nextval('public.agents_id_seq'::regclass);


--
-- Name: blockers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blockers ALTER COLUMN id SET DEFAULT nextval('public.blockers_id_seq'::regclass);


--
-- Name: epics id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.epics ALTER COLUMN id SET DEFAULT nextval('public.epics_id_seq'::regclass);


--
-- Name: events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events ALTER COLUMN id SET DEFAULT nextval('public.events_id_seq'::regclass);


--
-- Name: identities id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.identities ALTER COLUMN id SET DEFAULT nextval('public.identities_id_seq'::regclass);


--
-- Name: images id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.images ALTER COLUMN id SET DEFAULT nextval('public.images_id_seq'::regclass);


--
-- Name: labels id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.labels ALTER COLUMN id SET DEFAULT nextval('public.labels_id_seq'::regclass);


--
-- Name: notes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notes ALTER COLUMN id SET DEFAULT nextval('public.notes_id_seq'::regclass);


--
-- Name: owners id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.owners ALTER COLUMN id SET DEFAULT nextval('public.owners_id_seq'::regclass);


--
-- Name: project_logos id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_logos ALTER COLUMN id SET DEFAULT nextval('public.project_logos_id_seq'::regclass);


--
-- Name: project_pauses id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_pauses ALTER COLUMN id SET DEFAULT nextval('public.project_pauses_id_seq'::regclass);


--
-- Name: project_repositories id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_repositories ALTER COLUMN id SET DEFAULT nextval('public.project_repositories_id_seq'::regclass);


--
-- Name: projects id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects ALTER COLUMN id SET DEFAULT nextval('public.projects_id_seq'::regclass);


--
-- Name: replaced_texts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.replaced_texts ALTER COLUMN id SET DEFAULT nextval('public.replaced_texts_id_seq'::regclass);


--
-- Name: sessions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions ALTER COLUMN id SET DEFAULT nextval('public.sessions_id_seq'::regclass);


--
-- Name: spaces id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spaces ALTER COLUMN id SET DEFAULT nextval('public.spaces_id_seq'::regclass);


--
-- Name: stories id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stories ALTER COLUMN id SET DEFAULT nextval('public.stories_id_seq'::regclass);


--
-- Name: story_aliases id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.story_aliases ALTER COLUMN id SET DEFAULT nextval('public.story_aliases_id_seq'::regclass);


--
-- Name: story_labels id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.story_labels ALTER COLUMN id SET DEFAULT nextval('public.story_labels_id_seq'::regclass);


--
-- Name: tasks id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tasks ALTER COLUMN id SET DEFAULT nextval('public.tasks_id_seq'::regclass);


--
-- Name: weeks_off id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.weeks_off ALTER COLUMN id SET DEFAULT nextval('public.weeks_off_id_seq'::regclass);


--
-- Name: agent_tokens agent_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agent_tokens
    ADD CONSTRAINT agent_tokens_pkey PRIMARY KEY (id);


--
-- Name: agents agents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agents
    ADD CONSTRAINT agents_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: blockers blockers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blockers
    ADD CONSTRAINT blockers_pkey PRIMARY KEY (id);


--
-- Name: epics epics_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.epics
    ADD CONSTRAINT epics_pkey PRIMARY KEY (id);


--
-- Name: events events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_pkey PRIMARY KEY (id);


--
-- Name: identities identities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.identities
    ADD CONSTRAINT identities_pkey PRIMARY KEY (id);


--
-- Name: images images_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.images
    ADD CONSTRAINT images_pkey PRIMARY KEY (id);


--
-- Name: labels labels_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.labels
    ADD CONSTRAINT labels_pkey PRIMARY KEY (id);


--
-- Name: notes notes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notes
    ADD CONSTRAINT notes_pkey PRIMARY KEY (id);


--
-- Name: owners owners_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.owners
    ADD CONSTRAINT owners_pkey PRIMARY KEY (id);


--
-- Name: project_logos project_logos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_logos
    ADD CONSTRAINT project_logos_pkey PRIMARY KEY (id);


--
-- Name: project_pauses project_pauses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_pauses
    ADD CONSTRAINT project_pauses_pkey PRIMARY KEY (id);


--
-- Name: project_repositories project_repositories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_repositories
    ADD CONSTRAINT project_repositories_pkey PRIMARY KEY (id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: replaced_texts replaced_texts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.replaced_texts
    ADD CONSTRAINT replaced_texts_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- Name: spaces spaces_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spaces
    ADD CONSTRAINT spaces_pkey PRIMARY KEY (id);


--
-- Name: stories stories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stories
    ADD CONSTRAINT stories_pkey PRIMARY KEY (id);


--
-- Name: story_aliases story_aliases_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.story_aliases
    ADD CONSTRAINT story_aliases_pkey PRIMARY KEY (id);


--
-- Name: story_labels story_labels_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.story_labels
    ADD CONSTRAINT story_labels_pkey PRIMARY KEY (id);


--
-- Name: tasks tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tasks
    ADD CONSTRAINT tasks_pkey PRIMARY KEY (id);


--
-- Name: weeks_off weeks_off_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.weeks_off
    ADD CONSTRAINT weeks_off_pkey PRIMARY KEY (id);


--
-- Name: index_agent_tokens_on_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_agent_tokens_on_digest ON public.agent_tokens USING btree (digest);


--
-- Name: index_agent_tokens_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_agent_tokens_on_project_id ON public.agent_tokens USING btree (project_id);


--
-- Name: index_agent_tokens_on_space_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_agent_tokens_on_space_id ON public.agent_tokens USING btree (space_id);


--
-- Name: index_agent_tokens_one_per_computer; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_agent_tokens_one_per_computer ON public.agent_tokens USING btree (agent_id, lower((computer)::text)) WHERE (revoked_at IS NULL);


--
-- Name: index_agents_on_handle; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_agents_on_handle ON public.agents USING btree (handle);


--
-- Name: index_blockers_on_blocking_story_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blockers_on_blocking_story_id ON public.blockers USING btree (blocking_story_id);


--
-- Name: index_blockers_on_story_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blockers_on_story_id ON public.blockers USING btree (story_id);


--
-- Name: index_epics_on_project_id_and_position; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_epics_on_project_id_and_position ON public.epics USING btree (project_id, "position");


--
-- Name: index_events_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_events_on_project_id ON public.events USING btree (project_id);


--
-- Name: index_events_on_space_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_events_on_space_id ON public.events USING btree (space_id);


--
-- Name: index_events_on_story_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_events_on_story_id ON public.events USING btree (story_id);


--
-- Name: index_identities_on_owner_id_and_provider; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_identities_on_owner_id_and_provider ON public.identities USING btree (owner_id, provider);


--
-- Name: index_identities_on_provider_and_uid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_identities_on_provider_and_uid ON public.identities USING btree (provider, uid);


--
-- Name: index_images_on_story_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_images_on_story_id ON public.images USING btree (story_id);


--
-- Name: index_labels_on_project_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_labels_on_project_id_and_name ON public.labels USING btree (project_id, name);


--
-- Name: index_notes_on_story_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notes_on_story_id ON public.notes USING btree (story_id);


--
-- Name: index_owners_on_only_one; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_owners_on_only_one ON public.owners USING btree (only_one);


--
-- Name: index_project_logos_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_logos_on_project_id ON public.project_logos USING btree (project_id);


--
-- Name: index_project_pauses_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_pauses_on_project_id ON public.project_pauses USING btree (project_id);


--
-- Name: index_project_repositories_on_address; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_repositories_on_address ON public.project_repositories USING btree (address);


--
-- Name: index_project_repositories_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_repositories_on_project_id ON public.project_repositories USING btree (project_id);


--
-- Name: index_projects_on_space_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_projects_on_space_id ON public.projects USING btree (space_id);


--
-- Name: index_projects_on_space_id_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_projects_on_space_id_lower_name ON public.projects USING btree (space_id, lower((name)::text));


--
-- Name: index_replaced_texts_on_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_replaced_texts_on_event_id ON public.replaced_texts USING btree (event_id);


--
-- Name: index_replaced_texts_on_story_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_replaced_texts_on_story_id ON public.replaced_texts USING btree (story_id);


--
-- Name: index_sessions_on_owner_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sessions_on_owner_id ON public.sessions USING btree (owner_id);


--
-- Name: index_spaces_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_spaces_on_lower_name ON public.spaces USING btree (lower((name)::text));


--
-- Name: index_stories_on_epic_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_stories_on_epic_id ON public.stories USING btree (epic_id);


--
-- Name: index_stories_on_project_id_and_list_and_position; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_stories_on_project_id_and_list_and_position ON public.stories USING btree (project_id, list, "position");


--
-- Name: index_stories_on_project_id_and_number; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_stories_on_project_id_and_number ON public.stories USING btree (project_id, number);


--
-- Name: index_story_aliases_on_project_id_and_number; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_story_aliases_on_project_id_and_number ON public.story_aliases USING btree (project_id, number);


--
-- Name: index_story_aliases_on_story_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_story_aliases_on_story_id ON public.story_aliases USING btree (story_id);


--
-- Name: index_story_labels_on_label_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_story_labels_on_label_id ON public.story_labels USING btree (label_id);


--
-- Name: index_story_labels_on_story_id_and_label_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_story_labels_on_story_id_and_label_id ON public.story_labels USING btree (story_id, label_id);


--
-- Name: index_tasks_on_story_id_and_position; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_tasks_on_story_id_and_position ON public.tasks USING btree (story_id, "position");


--
-- Name: index_weeks_off_on_starts_on; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_weeks_off_on_starts_on ON public.weeks_off USING btree (starts_on);


--
-- Name: project_pauses_only_one_open; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX project_pauses_only_one_open ON public.project_pauses USING btree (project_id) WHERE (resumed_on IS NULL);


--
-- Name: events events_are_never_changed; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER events_are_never_changed BEFORE DELETE OR UPDATE ON public.events FOR EACH ROW EXECUTE FUNCTION public.refuse_to_rewrite_history();


--
-- Name: events events_are_never_truncated; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER events_are_never_truncated BEFORE TRUNCATE ON public.events FOR EACH STATEMENT EXECUTE FUNCTION public.refuse_to_rewrite_history();


--
-- Name: events fk_rails_0434b48643; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT fk_rails_0434b48643 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: replaced_texts fk_rails_0d72657fdc; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.replaced_texts
    ADD CONSTRAINT fk_rails_0d72657fdc FOREIGN KEY (story_id) REFERENCES public.stories(id);


--
-- Name: images fk_rails_3b43b86f02; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.images
    ADD CONSTRAINT fk_rails_3b43b86f02 FOREIGN KEY (story_id) REFERENCES public.stories(id);


--
-- Name: epics fk_rails_59316ce116; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.epics
    ADD CONSTRAINT fk_rails_59316ce116 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: events fk_rails_5c31824779; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT fk_rails_5c31824779 FOREIGN KEY (space_id) REFERENCES public.spaces(id);


--
-- Name: notes fk_rails_63af4f8d76; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notes
    ADD CONSTRAINT fk_rails_63af4f8d76 FOREIGN KEY (story_id) REFERENCES public.stories(id);


--
-- Name: agent_tokens fk_rails_6b68df8429; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agent_tokens
    ADD CONSTRAINT fk_rails_6b68df8429 FOREIGN KEY (agent_id) REFERENCES public.agents(id);


--
-- Name: project_repositories fk_rails_7a810d4121; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_repositories
    ADD CONSTRAINT fk_rails_7a810d4121 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: labels fk_rails_7de4989a69; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.labels
    ADD CONSTRAINT fk_rails_7de4989a69 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: identities fk_rails_8b9a5e1f3d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.identities
    ADD CONSTRAINT fk_rails_8b9a5e1f3d FOREIGN KEY (owner_id) REFERENCES public.owners(id);


--
-- Name: story_labels fk_rails_8d8e270710; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.story_labels
    ADD CONSTRAINT fk_rails_8d8e270710 FOREIGN KEY (story_id) REFERENCES public.stories(id);


--
-- Name: agent_tokens fk_rails_8f405d2e38; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agent_tokens
    ADD CONSTRAINT fk_rails_8f405d2e38 FOREIGN KEY (space_id) REFERENCES public.spaces(id) ON DELETE CASCADE;


--
-- Name: story_aliases fk_rails_971cd02a4f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.story_aliases
    ADD CONSTRAINT fk_rails_971cd02a4f FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: events fk_rails_986bef1da6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT fk_rails_986bef1da6 FOREIGN KEY (story_id) REFERENCES public.stories(id);


--
-- Name: projects fk_rails_a2246de8b6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT fk_rails_a2246de8b6 FOREIGN KEY (space_id) REFERENCES public.spaces(id);


--
-- Name: replaced_texts fk_rails_ac7945e424; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.replaced_texts
    ADD CONSTRAINT fk_rails_ac7945e424 FOREIGN KEY (event_id) REFERENCES public.events(id);


--
-- Name: stories fk_rails_b31bdfb64b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stories
    ADD CONSTRAINT fk_rails_b31bdfb64b FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_pauses fk_rails_bd49e5a480; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_pauses
    ADD CONSTRAINT fk_rails_bd49e5a480 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: stories fk_rails_c38db7e5e2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stories
    ADD CONSTRAINT fk_rails_c38db7e5e2 FOREIGN KEY (epic_id) REFERENCES public.epics(id);


--
-- Name: blockers fk_rails_cc6dc7ff27; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blockers
    ADD CONSTRAINT fk_rails_cc6dc7ff27 FOREIGN KEY (blocking_story_id) REFERENCES public.stories(id);


--
-- Name: agent_tokens fk_rails_d2d37bd8c9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agent_tokens
    ADD CONSTRAINT fk_rails_d2d37bd8c9 FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: tasks fk_rails_d6ce54bb96; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tasks
    ADD CONSTRAINT fk_rails_d6ce54bb96 FOREIGN KEY (story_id) REFERENCES public.stories(id);


--
-- Name: sessions fk_rails_d968535f02; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_rails_d968535f02 FOREIGN KEY (owner_id) REFERENCES public.owners(id);


--
-- Name: blockers fk_rails_da6f28ba41; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blockers
    ADD CONSTRAINT fk_rails_da6f28ba41 FOREIGN KEY (story_id) REFERENCES public.stories(id);


--
-- Name: story_aliases fk_rails_deca525cba; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.story_aliases
    ADD CONSTRAINT fk_rails_deca525cba FOREIGN KEY (story_id) REFERENCES public.stories(id);


--
-- Name: project_logos fk_rails_e61d9375d1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_logos
    ADD CONSTRAINT fk_rails_e61d9375d1 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: story_labels fk_rails_f21e32ccbb; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.story_labels
    ADD CONSTRAINT fk_rails_f21e32ccbb FOREIGN KEY (label_id) REFERENCES public.labels(id);


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261231000000'),
('20261226000000'),
('20261225000000'),
('20261224000000'),
('20261223100000'),
('20261223000000'),
('20261222200000'),
('20261222100000'),
('20261222000000'),
('20261221000000'),
('20261219210000'),
('20261219200000'),
('20261219100000'),
('20261219000000'),
('20261218000000'),
('20261217000000'),
('20261216200000'),
('20261216180000'),
('20261215200000'),
('20261215180000'),
('20261215160000'),
('20261215140000'),
('20261215120000'),
('20261215000000'),
('20261214210000'),
('20261214200000'),
('20261214190000'),
('20261214180000'),
('20261213230000'),
('20261213220000'),
('20261213210000'),
('20261213200000'),
('20261213180000'),
('20261212220000');

