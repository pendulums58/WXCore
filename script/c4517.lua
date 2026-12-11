-- WXDi-CP01-038 コード２４３４　健屋花那
-- 【出】：あなたの他の＜バーチャル＞のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは「【常】：対戦相手のターンの間、このシグニは対戦相手のレベル２以下の、ルリグとシグニの効果によってバニッシュされない。」を得る。（シグニとのバトルやパワーが０以下になった場合はバニッシュされる）
-- ライフバースト：カードを１枚引く。このターン、あなたの手札にあるシグニは《ガードアイコン》を得る。（《ガードアイコン》を持つシグニは【ガード】を得る）
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local h=e:GetHandler()
    Duel.SelectTarget(tp,function(x) return x~=h and virtual(x) end,tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで 얻는 【常】: 상대 턴에 레벨 2 이하 루리그·시그니의 효과로 바니시되지 않는다
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EFFECT_BANISH_IMMUNE)
    g:SetRange(LOCATION_SIGNI)
    g:SetCondition(function(e2) return Duel.GetTurnPlayer()~=e2:GetHandlerPlayer() end)
    g:SetValue(function(e2,sc,sp) return sp~=e2:GetHandlerPlayer() and (sc:IsSigni() or sc:IsType(TYPE_LRIG) or sc:IsType(TYPE_ASSIST_LRIG)) and sc:GetLevel()<=2 end)
    g:SetReset(RESET_PHASE+PHASE_END,2)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    -- [の間] 「このターン」 패의 시그니가 《ガードアイコン》을 얻는다
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_GUARD_ICON)
    e1:SetTargetRange(LOCATION_HAND,0)
    e1:SetTarget(function(e2,x) return x:IsSigni() end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(lb)
end
