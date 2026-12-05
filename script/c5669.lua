-- WXDi-P12-050 羅菌姫　ミコオシ//ディソナ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《みこみこ☆さんさんまぜまぜ》がいる場合、対戦相手は【みこみこ親衛隊】１つを得る。
-- 【自】：このシグニがアタックしたとき、以下の２つから１つを選ぶ。
-- ①対戦相手は手札を１枚捨てる。
-- ②あなたの手札が対戦相手より３枚以上多い場合、次の対戦相手のターン終了時まで、このシグニは【シャドウ（シグニ）】を得る。
-- ライフバースト：対戦相手のルリグ１体を対象とし、それを凍結する。
local s,id=GetID()
function s.initial_effect(c)
  -- 【みこみこ親衛隊】「【自】：あなたのターン終了時、あなたは手札を１枚捨てる。そうした場合、これを取り除く。」(얻은 플레이어의 능력, 여럿이면 따로, FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(5635) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local gone=false
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_TURN_END)
    g:SetCondition(function(e2,p) return not gone and Duel.GetTurnPlayer()==p end)
    g:SetOperation(function(e2,p) if aux.Discard(p,1)>0 then gone=true end end)
    g:SetOwnerPlayer(1-tp)
    Duel.RegisterEffect(g,1-tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      aux.Discard(1-tp,1)
      return
    end
    local h=e:GetHandler()
    local mine=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()
    local theirs=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()
    if mine<theirs+3 or not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_SHADOW)
    e1:SetValue(function(ef,sc) return sc~=nil and sc:IsSigni() end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e3)
end
