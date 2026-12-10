-- PR-Di035 OPEN DREAM LAND!
-- あなたのトラッシュから＜プリパラ＞のシグニを３枚まで対象とし、それらを手札に加える。次のあなたのアタックフェイズ開始時、あなたの場にそれぞれ共通する色を持ちレベルの異なる＜プリパラ＞のシグニが３体あり、
-- その色が白の場合、【シグニバリア】１つと【ルリグバリア】１つを得る。
-- 赤の場合、対戦相手のライフクロス１枚をトラッシュに置く。
-- 青の場合、カードを３枚引き、対戦相手は手札を３枚捨てる。
-- 緑の場合、対戦相手のすべてのシグニをエナゾーンに置く。
-- 黒の場合、対戦相手のデッキの上からカードを２０枚トラッシュに置く。
local s,id=GetID()
local pri=aux.ClassFilter(0,RACE_PRIPARA)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and pri(x) end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
    -- 다음 내 어택 페이즈 개시 시 한 번(상대 턴에 썼으면 다음 내 턴)
    local done=false
    local t=Effect.CreateEffect(e:GetHandler())
    t:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    t:SetDescription(aux.Ability(id,0))
    t:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    t:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()==tp2 and not done end)
    t:SetOperation(function(e2,tp2)
      done=true
      -- 같은 색을 모두 가지고 레벨이 다른 ＜プリパラ＞ 3체(FAQ 1: 그 색의 유닛). 셋이 같이 가진 색마다 처리
      local f=Duel.GetMatchingGroup(function(x) return x:IsSigni() and pri(x) end,tp2,LOCATION_SIGNI,0,nil)
      if f:GetCount()<3 or not aux.DistinctLevels(f) then return end
      local common=COLOR_WHITE|COLOR_RED|COLOR_BLUE|COLOR_GREEN|COLOR_BLACK
      for x in f:Iter() do common=common&x:GetColor() end
      if common&COLOR_WHITE~=0 then Duel.GainBarrier(tp2,0,1) Duel.GainBarrier(tp2,1,1) end
      if common&COLOR_RED~=0 then Duel.SendToTrash(Duel.GetLifetopGroup(1-tp2,1),REASON_EFFECT) end
      if common&COLOR_BLUE~=0 then
        Duel.Draw(tp2,3)
        Duel.SendToTrash(Duel.SelectDiscard(1-tp2,3,3),REASON_EFFECT+REASON_DISCARD)
      end
      -- 바니시가 아니다(FAQ 3)
      if common&COLOR_GREEN~=0 then Duel.SendToEna(Duel.GetMatchingGroup(Card.IsSigni,tp2,0,LOCATION_SIGNI,nil)) end
      if common&COLOR_BLACK~=0 then Duel.SendToTrash(Duel.GetDecktopGroup(1-tp2,20),REASON_EFFECT) end
    end)
    Duel.RegisterEffect(t,tp)
  end)
  c:RegisterEffect(e1)
end
