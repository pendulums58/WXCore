-- WX24-P3-014 占星術の巫女　リメンバ・ドウン
-- 【自】：あなたのメインフェイズ開始時、あなたのデッキの上からカードを４枚見る。その中から＜宇宙＞のシグニを１枚まで公開し手札に加え、残りを好きな順番でデッキの一番上に戻す。
-- 【起】《ゲーム１回》アストロジ《白×0》：あなたのデッキの一番上を見て、そのカードを裏向きでルリグゾーンに置く。次の対戦相手のアタックフェイズ開始時、そのカードを表向きにしてトラッシュに置き、このターン、対戦相手はそのカードと同じレベルのシグニでアタックできない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,4)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(aux.ClassFilter(0,RACE_UCHU),nil),0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then aux.ToDeckTopInOrder(tp,rest) end
  end)
  c:RegisterEffect(e1)
  -- 스펠이면 레벨이 없어 제한 없음(FAQ 1). 루리그 존에서 표향으로 한 때의 본래 레벨(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local x=Duel.GetDecktopGroup(tp,1):GetFirst()
    if not x then return end
    Duel.ConfirmCards(tp,Group.CreateGroup(x))
    Duel.PutLrigFaceDown(x)
    local done=false
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    e1:SetCondition(function(e2,tp2) return not done and Duel.GetTurnPlayer()~=tp2 end)
    e1:SetOperation(function(e2,tp2)
      if done then return end
      done=true
      if not x:IsLocation(LOCATION_LRIG_FACEDOWN) then return end
      Duel.RevealCards(Group.CreateGroup(x))
      local lv=x:IsSigni() and x:GetOriginalLevel() or nil
      Duel.SendToTrash(x,REASON_EFFECT)
      if not lv then return end
      -- [の間] 「このターン」
      local e3=Effect.CreateEffect(e:GetHandler())
      e3:SetType(EFFECT_TYPE_FIELD)
      e3:SetCode(EFFECT_CANNOT_ATTACK)
      e3:SetTargetRange(0,LOCATION_SIGNI)
      e3:SetTarget(function(e4,y) return y:IsSigni() and y:GetLevel()==lv end)
      e3:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e3,tp2)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END,3)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
